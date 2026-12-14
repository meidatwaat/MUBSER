import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../l10n/strings.dart';
import 'command_parser.dart';
import 'contacts_service.dart';
import 'permissions_service.dart';
import 'phone_service.dart';
import 'text_utils.dart';
import 'update_service.dart';
import 'voice_service.dart';

/// عقل مُبصر في نسخة الخيار الواحد: البحث في جهات الاتصال بالصوت
/// والاتصال بشخص من القائمة فقط. لا بحث إنترنت ولا واتساب ولا تطبيقات
/// زر التحديث مخفي حتى تُؤكَّد نسخة أحدث منشورة، وأيقونة إعدادات للأذونات.
class AppController extends ChangeNotifier {
  final VoiceService voice;
  final ContactsService contacts;
  final UpdateService updateService;
  final PermissionsService permissions;
  final Future<bool> Function(String phone) _makeCall;
  final Future<void> Function() _closeApp;

  /// تطلبه الشاشة الرئيسية لفتح قائمة الاتصال من أمر صوتي.
  void Function()? onOpenContactsRequest;

  /// تطلبه الشاشة الرئيسية لفتح الإعدادات والأذونات من أمر صوتي.
  void Function()? onOpenSettingsRequest;

  AppController({
    required this.voice,
    required this.contacts,
    UpdateService? updateService,
    PermissionsService? permissions,
    Future<bool> Function(String phone)? makeCall,
    Future<void> Function()? closeApp,
  })  : updateService = updateService ?? UpdateService(),
        permissions = permissions ?? PermissionsService(),
        _makeCall = makeCall ?? PhoneService.makeCall,
        _closeApp = closeApp ?? SystemNavigator.pop;

  Strings get s => const Strings();

  String status = '';
  String heardText = '';
  bool isListening = false;
  bool isSpeaking = false;
  bool voiceLoopRunning = false;
  bool contactsPermissionMissing = false;
  List<VoiceContact> lastMatches = [];

  bool _updateRunning = false;
  bool get updateRunning => _updateRunning;

  /// نسبة تنزيل التحديث من 0 إلى 1، أو null قبل/بعد التنزيل.
  double? updateProgress;

  bool _voiceLoopDesired = false;
  Future<void>? _voiceLoopFuture;
  bool _awaitingName = false;
  List<VoiceContact> _pendingChoices = [];
  int? _nextReadOffset;

  /// نسخة أحدث مؤكدة منشورة، أو null. زر التحديث لا يُرسم أصلاً
  /// ما دامت null: قبل الفحص، وإن كان البرنامج محدثاً، وبلا إنترنت.
  UpdateInfo? availableUpdate;
  String? _announcedUpdateTag;
  bool _resumeVoiceOnReturn = false;

  /// فحص صامت عند الفتح والرجوع. لا ينزّل شيئاً: عند تأكيد نسخة أحدث
  /// يُظهر الزر ويعلن مرة واحدة لكل وسم، والتنزيل ينتظر ضغطة المستخدم.
  Future<void> checkForUpdateOnLaunch() async {
    if (_updateRunning) return;
    _updateRunning = true;
    var pausedVoice = false;
    try {
      final check = await updateService.checkForUpdate();
      if (check.error) return; // بلا إنترنت: صمت، والزر على حاله
      availableUpdate = check.info;
      notifyListeners();
      final info = check.info;
      if (info == null || _announcedUpdateTag == info.tag) return;
      _announcedUpdateTag = info.tag;
      pausedVoice = await pauseVoiceLoop();
      await speak(s.updateAvailable);
    } finally {
      _updateRunning = false;
      notifyListeners();
      if (pausedVoice && _voiceLoopDesired) {
        unawaited(startVoiceLoop(greet: false));
      }
    }
  }

  /// ضغطة زر التحديث الظاهر: تنزيل مع النسبة ثم مثبّت أندرويد.
  Future<void> installAvailableUpdate() async {
    final info = availableUpdate;
    if (info == null || _updateRunning) return;
    _updateRunning = true;
    updateProgress = null;
    notifyListeners();
    var pausedVoice = false;
    var resumeVoice = true;
    try {
      pausedVoice = await pauseVoiceLoop();
      if (!await updateService.canInstallPackages()) {
        await speak(s.allowInstallUnknown);
        await updateService.openInstallSettings();
        // الإعدادات في المقدمة؛ الزر يبقى ظاهراً للضغط بعد الرجوع.
        _resumeVoiceOnReturn = pausedVoice;
        resumeVoice = false;
        return;
      }
      updateProgress = 0;
      _setStatus('${s.downloadingUpdate} 0%');
      final ok = await updateService.downloadAndInstall(
        info.apkUrl,
        onProgress: (received, total) {
          if (total > 0) {
            updateProgress = (received / total).clamp(0, 1).toDouble();
            _setStatus('${s.downloadingUpdate} ${received * 100 ~/ total}%');
          } else {
            _setStatus(s.downloadingUpdate);
          }
        },
      );
      if (ok) {
        // شاشة مثبّت أندرويد في المقدمة، وضغطة «تثبيت» فيها إجبارية.
        _setStatus(s.updateInstallerOpened);
        _resumeVoiceOnReturn = pausedVoice;
        resumeVoice = false;
      } else {
        await speak(s.updateDownloadFailed);
      }
    } finally {
      _updateRunning = false;
      updateProgress = null;
      notifyListeners();
      if (pausedVoice && resumeVoice && _voiceLoopDesired) {
        unawaited(startVoiceLoop(greet: false));
      }
    }
  }

  /// عند الرجوع للتطبيق: إعادة تحميل جهات الاتصال إن مُنح الإذن
  /// (بلا نافذة مفاجئة)، فحص تحديث صامت، واستئناف الصوت إن كان
  /// موقوفاً من أجل إعدادات التثبيت أو المثبّت. لا تتكرر التحية.
  Future<void> onResumed() async {
    await refreshContacts();
    await checkForUpdateOnLaunch();
    if (_resumeVoiceOnReturn) {
      _resumeVoiceOnReturn = false;
      if (_voiceLoopDesired && !voiceLoopRunning) {
        unawaited(startVoiceLoop(greet: false));
      }
    }
  }

  /// إعادة قراءة جهات الاتصال بعد منح الإذن، بلا طلب جديد.
  Future<void> refreshContacts() async {
    contactsPermissionMissing = !await contacts.load(request: false);
    notifyListeners();
  }

  /// يوقف الاستماع وينتظر خروج الحلقة، مع بقاء رغبة المستخدم كما هي.
  /// يرجع true إن كانت الحلقة شغالة فعلاً.
  Future<bool> pauseVoiceLoop() async {
    if (!voiceLoopRunning) return false;
    voiceLoopRunning = false;
    notifyListeners();
    await voice.stopListening();
    await voice.stopSpeaking();
    await _voiceLoopFuture;
    return true;
  }

  /// استئناف بعد شاشة الأذونات إن كانت الحلقة مطلوبة أصلاً.
  void resumeVoiceLoopIfDesired() {
    if (_voiceLoopDesired && !voiceLoopRunning) {
      unawaited(startVoiceLoop(greet: false));
    }
  }

  Future<void> init() async {
    await voice.init();
    contactsPermissionMissing = !await contacts.load();
  }

  void _setStatus(String text) {
    status = text;
    notifyListeners();
  }

  Future<void> speak(String text) async {
    isSpeaking = true;
    _setStatus(text);
    await voice.speak(text);
    isSpeaking = false;
    notifyListeners();
  }

  /// التحية بالضبط، ثم الاستماع مباشرة — بلا قائمة أوامر.
  /// عند الاستئناف بعد تحديث لا تتكرر التحية.
  Future<void> startVoiceLoop({bool greet = true}) {
    _voiceLoopDesired = true;
    if (voiceLoopRunning) return _voiceLoopFuture ?? Future.value();
    voiceLoopRunning = true;
    notifyListeners();
    final future = _runVoiceLoop(greet: greet);
    _voiceLoopFuture = future;
    return future;
  }

  Future<void> _runVoiceLoop({required bool greet}) async {
    try {
      if (!await voice.ensureMicPermission()) {
        if (voiceLoopRunning) await speak(s.micDenied);
        return;
      }
      if (!voice.sttAvailable) {
        if (voiceLoopRunning) await speak(s.sttUnavailable);
        return;
      }
      if (greet) {
        await speak(s.welcome);
        if (contactsPermissionMissing && voiceLoopRunning) {
          await speak(s.contactsPermissionNeeded);
        }
      }
      while (voiceLoopRunning) {
        final heard = await _listenOnce();
        if (!voiceLoopRunning) break;
        if (heard == null || heard.trim().isEmpty) {
          await speak(s.didNotHear);
          continue;
        }
        await handleCommand(heard);
      }
    } finally {
      voiceLoopRunning = false;
      isListening = false;
      notifyListeners();
    }
  }

  Future<void> stopVoiceLoop() async {
    _voiceLoopDesired = false;
    if (!voiceLoopRunning) return;
    voiceLoopRunning = false;
    notifyListeners();
    await voice.stopListening();
    await voice.stopSpeaking();
    await _voiceLoopFuture;
  }

  Future<String?> _listenOnce() async {
    isListening = true;
    _setStatus(s.listening);
    final heard = await voice.listenOnce();
    isListening = false;
    if (heard != null && heard.trim().isNotEmpty) {
      heardText = heard;
      _setStatus('${s.iHeard}$heard');
    }
    notifyListeners();
    return heard;
  }

  Future<void> handleCommand(String text) async {
    final cmd = CommandParser.parse(text);
    switch (cmd.intent) {
      case Intent.continueReading:
        _awaitingName = false;
        if (_nextReadOffset == null) {
          await speak(s.endOfContacts);
        } else {
          await _readContactsAloud(start: _nextReadOffset!);
        }
      case Intent.listContacts:
        _awaitingName = false;
        await _openContactsList();
      case Intent.readContacts:
        _awaitingName = false;
        await _readContactsAloud();
      case Intent.searchPrompt:
        _awaitingName = true;
        _pendingChoices = [];
        await speak(s.searchWhom);
      case Intent.searchContact:
      case Intent.callContact:
        _awaitingName = false;
        await searchAndCall(cmd.arg ?? '');
      case Intent.bareName:
        if (!_awaitingName && _pendingChoices.isNotEmpty) {
          if (await _tryPickPending(text)) return;
        }
        _awaitingName = false;
        await searchAndCall(cmd.arg ?? text);
      case Intent.closeApp:
        await speak(s.closingApp);
        _voiceLoopDesired = false;
        voiceLoopRunning = false;
        await voice.stopListening();
        await voice.stopSpeaking();
        notifyListeners();
        await _closeApp();
      case Intent.openSettings:
        await speak(s.openingSettings);
        // نخرج من حلقة الصوت أولاً حتى لا تنتظر الشاشة الحلقة التي
        // فتحتها؛ الرجوع من الشاشة يستأنف الاستماع بلا تحية.
        voiceLoopRunning = false;
        notifyListeners();
        onOpenSettingsRequest?.call();
      case Intent.unsupported:
        await speak(s.contactsOnly);
      case Intent.unknown:
        await speak(s.didNotHear);
    }
  }

  /// تحميل جهات الاتصال، وطلب الإذن مباشرة إن لم يكن ممنوحاً.
  Future<bool> _ensureContacts() async {
    if (!contacts.isLoaded) {
      contactsPermissionMissing = !await contacts.load();
    }
    if (contactsPermissionMissing) {
      await speak(s.contactsPermissionNeeded);
      return false;
    }
    return true;
  }

  /// البحث في جهات الاتصال فقط: واحد يُتصل به، عدة يُقرأون مرقّمين،
  /// ولا نتيجة تعني «لم أجد» — أبداً لا بحث إنترنت.
  Future<void> searchAndCall(String name) async {
    if (!await _ensureContacts()) return;
    final matches = contacts.findByName(name);
    lastMatches = matches;
    notifyListeners();
    if (matches.isEmpty) {
      _pendingChoices = [];
      await speak(s.noContactFound);
      return;
    }
    if (matches.length == 1) {
      await speak('${s.foundPerson}${matches.first.name}');
      await callContact(matches.first);
      return;
    }
    _pendingChoices = matches;
    final buf = StringBuffer(s.foundMatchingNames);
    for (var i = 0; i < matches.length; i++) {
      buf.write('${i + 1}: ${matches[i].name}. ');
    }
    buf.write(s.sayNumberOrName);
    await speak(buf.toString());
  }

  Future<void> callContact(VoiceContact contact) async {
    _pendingChoices = [];
    await speak('${s.calling}${contact.name}');
    if (!await _makeCall(contact.phone)) {
      await speak(s.callFailed);
    }
  }

  /// اختيار من النتائج/القائمة المقروءة بالرقم أو الاسم.
  /// يرجع true إن عولج الكلام كاختيار (اتصال أو طلب توضيح).
  Future<bool> _tryPickPending(String choice) async {
    final number = parseChoiceNumber(choice);
    if (number != null) {
      if (number >= 1 && number <= _pendingChoices.length) {
        await callContact(_pendingChoices[number - 1]);
      } else {
        await speak(s.sayNumberOrName);
      }
      return true;
    }
    final byName = _pendingChoices
        .where((c) => nameMatches(normalizeArabic(choice), c.name))
        .toList();
    if (byName.length == 1) {
      await callContact(byName.first);
      return true;
    }
    if (byName.length > 1) {
      await speak(s.sayNumberOrName);
      return true;
    }
    return false;
  }

  Future<void> _openContactsList() async {
    if (!await _ensureContacts()) return;
    if (contacts.all.isEmpty) {
      await speak(s.noContacts);
      return;
    }
    await speak(s.openedContacts);
    onOpenContactsRequest?.call();
  }

  /// «اقرأ القائمة»: 10 أسماء مرقّمة في كل مرة؛ «كمل» للمتابعة،
  /// أو الرقم/الاسم للاتصال.
  Future<void> _readContactsAloud({int start = 0}) async {
    if (!await _ensureContacts()) return;
    if (contacts.all.isEmpty) {
      await speak(s.noContacts);
      return;
    }
    if (start >= contacts.all.length) {
      _nextReadOffset = null;
      await speak(s.endOfContacts);
      return;
    }
    final chunk = contacts.all.skip(start).take(10).toList();
    _pendingChoices = chunk;
    final hasMore = start + chunk.length < contacts.all.length;
    _nextReadOffset = hasMore ? start + chunk.length : null;
    final buf = StringBuffer('${s.contactsTitle}: ');
    for (var i = 0; i < chunk.length; i++) {
      buf.write('${i + 1}: ${chunk[i].name}. ');
    }
    buf.write(hasMore ? s.continueReading : s.sayNumberOrName);
    await speak(buf.toString());
  }
}
