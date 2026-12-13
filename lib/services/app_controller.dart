import 'package:flutter/foundation.dart';
import 'package:permission_handler/permission_handler.dart';

import '../l10n/strings.dart';
import 'command_parser.dart';
import 'contacts_service.dart';
import 'phone_service.dart';
import 'settings_service.dart';
import 'text_utils.dart';
import 'update_service.dart';
import 'voice_service.dart';
import 'whatsapp_service.dart';

/// عقل مُبصر: يستقبل الكلام المسموع، يفهمه، ينفذه، ويرد صوتياً.
/// الشاشات تعرض الحالة فقط؛ كل المنطق هنا.
class AppController extends ChangeNotifier {
  final SettingsService settings;
  final VoiceService voice;
  final ContactsService contacts;
  final UpdateService updateService;

  /// تطلبه الشاشة الرئيسية لفتح صفحة من أمر صوتي
  /// ('contacts' / 'whatsapp' / 'settings'). تُضبط من الواجهة فقط.
  void Function(String route)? onNavigateRequest;

  AppController({
    required this.settings,
    required this.voice,
    required this.contacts,
    UpdateService? updateService,
  }) : updateService = updateService ?? UpdateService();

  Strings get s => Strings(settings.languageCode);

  String status = '';
  String heardText = '';
  bool isListening = false;
  bool isSpeaking = false;
  bool voiceLoopRunning = false;

  /// true إن تعذّر تحميل جهات الاتصال لأن إذن الوصول مرفوض —
  /// حينها القائمة والاتصال بالأسماء لن يعملا، فيجب إخبار المستخدم
  /// بالسبب صراحةً بدل رسالة "لم أجد هذا الاسم" المضللة.
  bool contactsPermissionMissing = false;

  List<VoiceContact> lastMatches = [];
  List<WhatsappMessage> lastWhatsapp = [];
  int whatsappIndex = 0;

  String? _lastSpoken;
  bool _updateRunning = false;

  /// فحص التحديث عند فتح التطبيق (صامت: لا يقول شيئاً إن لم يوجد تحديث
  /// أو تعذر الفحص). يُستدعى دون انتظار من main حتى لا يؤخر فتح التطبيق.
  Future<void> checkForUpdateOnLaunch() async {
    await _runUpdateFlow(silent: true);
  }

  /// فحص التحديث بأمر صوتي ("حدث التطبيق") — يرد دائماً بالنتيجة.
  Future<void> checkForUpdateManual() async {
    await _runUpdateFlow(silent: false);
  }

  Future<void> _runUpdateFlow({required bool silent}) async {
    if (_updateRunning) return;
    _updateRunning = true;
    try {
      final check = await updateService.checkForUpdate();
      if (check.error) {
        if (!silent) await speak(s.updateCheckFailed);
        return;
      }
      final info = check.info;
      if (info == null) {
        if (!silent) await speak(s.noUpdateAvailable);
        return;
      }
      if (!await updateService.canInstallPackages()) {
        await speak(s.allowInstallUnknown);
        await updateService.openInstallSettings();
        return;
      }
      await speak(s.updateAvailable);
      // التنزيل قد يستغرق دقائق (الملف ~180 ميجا): اعرض النسبة في
      // الحالة حتى لا يبدو التطبيق متوقفاً أثناء التنزيل.
      final ok = await updateService.downloadAndInstall(
        info.apkUrl,
        onProgress: (received, total) {
          if (total > 0) {
            _setStatus('${s.downloadingUpdate} ${received * 100 ~/ total}%');
          }
        },
      );
      if (!ok) await speak(s.updateDownloadFailed);
    } finally {
      _updateRunning = false;
    }
  }

  Future<void> init() async {
    await voice.init();
    // load() ترجع false إن رُفض إذن جهات الاتصال.
    contactsPermissionMissing = !await contacts.load();
  }

  void _setStatus(String text) {
    status = text;
    notifyListeners();
  }

  Future<void> speak(String text) async {
    _lastSpoken = text;
    isSpeaking = true;
    notifyListeners();
    _setStatus(text);
    await voice.speak(text);
    isSpeaking = false;
    notifyListeners();
  }

  /// حلقة الاستماع المستمرة في الشاشة الرئيسية:
  /// اسأل -> استمع -> نفّذ -> كرر. تتوقف عند [stopVoiceLoop].
  Future<void> startVoiceLoop() async {
    if (voiceLoopRunning) return;
    voiceLoopRunning = true;
    // الميكروفون والتعرف على الكلام قبل أي كلام — وإلا يدور في "لم أسمعك"
    if (!await voice.ensureMicPermission()) {
      await speak(s.micDenied);
      voiceLoopRunning = false;
      return;
    }
    if (!voice.sttAvailable) {
      await speak(s.sttUnavailable);
      voiceLoopRunning = false;
      return;
    }
    await speak(s.welcome);
    // إن كان إذن جهات الاتصال مرفوضاً، قل ذلك فوراً عند الفتح —
    // وإلا سيبدو أن القائمة والاتصال معطّلان دون سبب.
    if (contactsPermissionMissing) {
      await speak(s.contactsPermissionNeeded);
    }
    while (voiceLoopRunning) {
      await speak(s.mainMenu);
      final heard = await _listenOnce();
      if (!voiceLoopRunning) break;
      if (heard == null || heard.trim().isEmpty) {
        await speak(s.didNotHear);
        continue;
      }
      await handleCommand(heard);
    }
  }

  Future<void> stopVoiceLoop() async {
    voiceLoopRunning = false;
    await voice.stopListening();
    await voice.stopSpeaking();
  }

  /// استماع لمرة واحدة مع تحديث الحالة على الشاشة.
  Future<String?> _listenOnce() async {
    isListening = true;
    _setStatus(s.listening);
    notifyListeners();
    final heard = await voice.listenOnce();
    isListening = false;
    if (heard != null && heard.trim().isNotEmpty) {
      heardText = heard;
      _setStatus('${s.iHeard}$heard');
    }
    notifyListeners();
    return heard;
  }

  /// استماع لمرة واحدة من زر (خارج الحلقة).
  Future<String?> listenOncePublic() => _listenOnce();

  /// تنفيذ أمر صوتي بعد فهمه.
  Future<void> handleCommand(String text) async {
    final cmd = CommandParser.parse(text);
    switch (cmd.intent) {
      case Intent.help:
        await speak(s.help);
        break;
      case Intent.repeat:
        if (_lastSpoken != null) await speak(_lastSpoken!);
        break;
      case Intent.goHome:
        // الشاشة الرئيسية هي المكان الحالي غالباً؛ نكتفي بالرد.
        await speak(s.mainMenu);
        break;
      case Intent.time:
        await speak(s.timeIs(DateTime.now()));
        break;
      case Intent.date:
        await speak(s.dateIs(DateTime.now()));
        break;
      case Intent.changeLanguage:
        await _changeLanguage(cmd.langCode);
        break;
      case Intent.setRate:
        await _setRate(cmd.arg == 'faster');
        break;
      case Intent.checkUpdate:
        await checkForUpdateManual();
        break;
      case Intent.callContact:
        await callContactByName(cmd.arg ?? '');
        break;
      case Intent.listContacts:
        await _openContactsList();
        break;
      case Intent.searchContact:
        await _searchContactPrompt();
        break;
      case Intent.readContacts:
        await _readContactsAloud();
        break;
      case Intent.endCall:
        await _endCall();
        break;
      case Intent.readWhatsapp:
        await readWhatsappAloud();
        break;
      case Intent.readWhatsappSenders:
        await _readWhatsappSenders();
        break;
      case Intent.readUnreadWhatsapp:
        await _readUnreadWhatsapp();
        break;
      case Intent.searchWhatsappContact:
        await _searchWhatsappContactFlow(name: cmd.arg);
        break;
      case Intent.openWhatsapp:
        await speak(s.openingWhatsapp);
        final waOk =
            await PhoneService.launchAppByPackage('com.whatsapp') ||
                await WhatsappService.openWhatsApp();
        if (!waOk) {
          await speak(s.whatsappNotInstalled);
        } else {
          await _whatsappMenu();
        }
        break;
      case Intent.openApp:
        await _openApp(cmd.arg ?? '');
        break;
      case Intent.openWebsite:
        await _openWebsite(cmd.arg ?? '');
        break;
      case Intent.searchWeb:
        // أولاً: ابحث في جهات الاتصال — إن وُجد الاسم اتصل به،
        // وإلا ابحث في الإنترنت كما كان من قبل.
        final query = cmd.arg ?? '';
        if (!contacts.isLoaded) await contacts.load();
        final found = contacts.findByName(query);
        if (found.isNotEmpty) {
          await _searchContactByName(query);
        } else {
          await speak('${s.searchingWeb}$query');
          await PhoneService.webSearch(query);
        }
        break;
      case Intent.toggleFeature:
        await _toggleFeature(cmd);
        break;
      case Intent.openSettings:
        // يفتح صفحة إعدادات التطبيق في النظام (منها يُفعَّل إذن
        // جهات الاتصال) — أمر صوتي يغني عن الوصول إليها باللمس.
        await openAppSettings();
        await speak(s.openingAppSettings);
        break;
      case Intent.unknown:
        await speak(s.didNotUnderstand);
        break;
    }
  }

  // ---------- الاتصال ----------

  /// يعيد تحميل جهات الاتصال إن لم تكن محمّلة، ويحدّث علم نقص الإذن
  /// (فقد يكون المستخدم فعّل الإذن من الإعدادات ثم عاد للتطبيق).
  Future<void> _ensureContactsLoaded() async {
    if (!contacts.isLoaded) {
      contactsPermissionMissing = !await contacts.load();
    }
  }

  /// رسالة الخطأ المناسبة عند عدم العثور على اسم: نقص إذن جهات الاتصال
  /// له رسالة مختلفة عن "الاسم غير موجود".
  Future<void> _speakNoContact() async {
    await speak(
      contactsPermissionMissing
          ? s.contactsPermissionNeeded
          : s.noContactFound,
    );
  }

  Future<void> callContactByName(String name) async {
    await _ensureContactsLoaded();
    final matches = contacts.findByName(name);
    lastMatches = matches;
    notifyListeners();
    if (matches.isEmpty) {
      await _speakNoContact();
      return;
    }
    if (matches.length == 1) {
      await speak('${s.calling}${matches.first.name}');
      await PhoneService.makeCall(matches.first.phone);
      return;
    }
    // عدة نتائج: اقرأها واطلب الاختيار بالرقم أو الاسم
    final buf = StringBuffer(s.foundContacts);
    for (var i = 0; i < matches.length; i++) {
      buf.write('${i + 1}: ${matches[i].name}. ');
    }
    buf.write(s.sayNumberOrName);
    await speak(buf.toString());
    final choice = await _listenOnce();
    if (choice == null) return;
    final picked = _pickFromMatches(choice, matches);
    if (picked != null) {
      await speak('${s.calling}${picked.name}');
      await PhoneService.makeCall(picked.phone);
    } else {
      await speak(s.noContactFound);
    }
  }

  VoiceContact? _pickFromMatches(String choice, List<VoiceContact> matches) {
    final n = choice.trim();
    final num = int.tryParse(n);
    if (num != null && num >= 1 && num <= matches.length) {
      return matches[num - 1];
    }
    final byName = contacts.findByName(n);
    if (byName.isNotEmpty) return byName.first;
    return null;
  }

  /// "افتح قائمة الاتصال": يفتح شاشة جهات الاتصال ويؤكد صوتياً.
  Future<void> _openContactsList() async {
    await _ensureContactsLoaded();
    if (contacts.all.isEmpty) {
      await _speakNoContact();
      return;
    }
    await speak(s.openedContacts);
    onNavigateRequest?.call('contacts');
  }

  /// "ابحث عن" بدون اسم: اسأل عن الاسم ثم ابحث.
  Future<void> _searchContactPrompt() async {
    await speak(s.searchWhom);
    final heard = await _listenOnce();
    if (heard == null || heard.trim().isEmpty) return;
    await _searchContactByName(heard);
  }

  /// "ابحث عن <اسم>": ابحث في جهات الاتصال أولاً.
  /// نتيجة واحدة: "وجدت الشخص" ثم اتصل. عدة نتائج: اذكر الأسماء
  /// المطابقة واطلب الاختيار بالرقم أو الاسم ثم اتصل بالمختار.
  /// لا نتائج: "لم أجد هذا الاسم".
  Future<void> _searchContactByName(String name) async {
    await _ensureContactsLoaded();
    final matches = contacts.findByName(name);
    lastMatches = matches;
    notifyListeners();
    if (matches.isEmpty) {
      await _speakNoContact();
      return;
    }
    if (matches.length == 1) {
      await speak(
        '${s.foundPerson}${matches.first.name}. ${s.calling}${matches.first.name}',
      );
      await PhoneService.makeCall(matches.first.phone);
      return;
    }
    final buf = StringBuffer(s.foundMatchingNames);
    for (var i = 0; i < matches.length; i++) {
      buf.write('${i + 1}: ${matches[i].name}. ');
    }
    buf.write(s.sayNumberOrName);
    await speak(buf.toString());
    final choice = await _listenOnce();
    if (choice == null) return;
    final picked = _pickFromMatches(choice, matches);
    if (picked != null) {
      await speak('${s.calling}${picked.name}');
      await PhoneService.makeCall(picked.phone);
    } else {
      await speak(s.noContactFound);
    }
  }

  /// "اقرأ القائمة": اقرأ الأسماء 10 في كل مرة؛ "كمل" للمتابعة،
  /// أو قل اسماً/رقماً للاتصال به.
  Future<void> _readContactsAloud({int start = 0}) async {
    if (!contacts.isLoaded) await contacts.load();
    if (contacts.all.isEmpty || start >= contacts.all.length) {
      await speak(s.noContactFound);
      return;
    }
    final chunk = contacts.all.skip(start).take(10).toList();
    final names = chunk.map((c) => c.name).join('، ');
    final hasMore = start + chunk.length < contacts.all.length;
    await speak(
      '${s.contactsTitle}: $names. ${hasMore ? s.continueReading : s.sayContactName}',
    );
    final heard = await _listenOnce();
    if (heard == null || heard.trim().isEmpty) return;
    final n = normalizeArabic(heard);
    if (hasMore &&
        (n.contains('كمل') ||
            n.contains('التالي') ||
            n.contains('more') ||
            n.contains('next'))) {
      await _readContactsAloud(start: start + chunk.length);
      return;
    }
    await callContactByName(heard);
  }

  /// "انهي المكالمة": يحاول إنهاء المكالمة عبر أندرويد.
  /// ملاحظة: أندرويد يمنع ذلك عادةً إلا لتطبيق الاتصال الافتراضي،
  /// فعند الفشل يُقال ذلك صراحة بدلاً من ادعاء النجاح.
  Future<void> _endCall() async {
    final ok = await PhoneService.endCall();
    await speak(ok ? s.callEnded : s.endCallFailed);
  }

  // ---------- واتساب ----------

  Future<void> readWhatsappAloud() async {
    final msgs = await WhatsappService.recentMessages();
    lastWhatsapp = msgs;
    whatsappIndex = 0;
    notifyListeners();
    if (msgs.isEmpty) {
      await speak(s.noWhatsappMessages);
      return;
    }
    await speak(s.readingWhatsapp);
    await _speakWhatsappAt(0);
  }

  Future<void> _speakWhatsappAt(int i) async {
    if (i < 0 || i >= lastWhatsapp.length) return;
    whatsappIndex = i;
    notifyListeners();
    final m = lastWhatsapp[i];
    await speak('${s.from}${m.sender}: ${m.text}');
  }

  Future<void> nextWhatsapp() async {
    if (whatsappIndex + 1 < lastWhatsapp.length) {
      await _speakWhatsappAt(whatsappIndex + 1);
    } else {
      await speak(s.noWhatsappMessages);
    }
  }

  /// قائمة واتساب بعد فتح التطبيق: اقرأ الأسماء، أو الرسائل غير
  /// المقروءة، أو ابحث عن شخص.
  Future<void> _whatsappMenu() async {
    await speak(s.whatsappMenu);
    final heard = await _listenOnce();
    if (heard == null || heard.trim().isEmpty) return;
    final n = normalizeArabic(heard);
    if (n.contains('اسماء')) {
      await _readWhatsappSenders();
      return;
    }
    if (n.contains('غير المقروءه') || n.contains('رسايل')) {
      await _readUnreadWhatsapp();
      return;
    }
    if (n.contains('ابحث') || n.contains('دور')) {
      await _searchWhatsappContactFlow();
      return;
    }
    await speak(s.didNotUnderstand);
  }

  /// "اقرأ أسماء الواتساب": أسماء مرسلي آخر الرسائل الملتقطة.
  Future<void> _readWhatsappSenders() async {
    final msgs = await WhatsappService.recentMessages();
    final senders = <String>[];
    for (final m in msgs) {
      if (m.sender.trim().isNotEmpty && !senders.contains(m.sender)) {
        senders.add(m.sender);
      }
    }
    if (senders.isEmpty) {
      await speak(s.noWhatsappMessages);
      return;
    }
    await speak('${s.whatsappSenders}${senders.join('، ')}');
  }

  /// "اقرأ الرسائل غير المقروءة": الإشعارات الحالية هي عملياً
  /// الرسائل التي لم تُقرأ بعد (تختفي بقراءتها أو مسحها).
  Future<void> _readUnreadWhatsapp() async {
    final msgs = await WhatsappService.recentMessages();
    lastWhatsapp = msgs;
    whatsappIndex = 0;
    notifyListeners();
    if (msgs.isEmpty) {
      await speak(s.noWhatsappMessages);
      return;
    }
    await speak(s.readingUnreadWhatsapp);
    await _speakWhatsappAt(0);
  }

  /// "ابحث في الواتساب عن <اسم>": ابحث في جهات الاتصال وافتح محادثة
  /// الشخص. ملاحظة صريحة: واتساب لا يسمح لأي تطبيق خارجي بإرسال
  /// رسائل، فالتطبيق يفتح المحادثة والمستخدم يسجّل الرسالة الصوتية
  /// بنفسه من زر الميكروفون داخل واتساب.
  Future<void> _searchWhatsappContactFlow({String? name}) async {
    var query = name;
    if (query == null || query.trim().isEmpty) {
      await speak(s.whatsappSearchWhom);
      final heard = await _listenOnce();
      if (heard == null || heard.trim().isEmpty) return;
      query = heard;
    }
    if (!contacts.isLoaded) await contacts.load();
    final matches = contacts.findByName(query);
    lastMatches = matches;
    notifyListeners();
    if (matches.isEmpty) {
      await speak(s.noContactFound);
      return;
    }
    VoiceContact? picked;
    if (matches.length == 1) {
      picked = matches.first;
    } else {
      final buf = StringBuffer(s.foundMatchingNames);
      for (var i = 0; i < matches.length; i++) {
        buf.write('${i + 1}: ${matches[i].name}. ');
      }
      buf.write(s.sayNumberOrName);
      await speak(buf.toString());
      final choice = await _listenOnce();
      if (choice == null) return;
      picked = _pickFromMatches(choice, matches);
    }
    if (picked == null) {
      await speak(s.noContactFound);
      return;
    }
    await speak('${s.openingWhatsappChat}${picked.name}');
    final ok = await WhatsappService.openWhatsApp(phone: picked.phone);
    if (!ok) {
      await speak(s.whatsappNotInstalled);
      return;
    }
    await speak(s.whatsappVoiceNoteHint);
  }

  // ---------- التطبيقات والإنترنت ----------

  Future<void> _openApp(String target) async {
    var key = target.toLowerCase().trim();
    if (key.startsWith('ال')) key = key.substring(2);
    final known = knownApps[key];
    await speak('${s.openingApp}$target');
    var ok = false;
    if (known != null) {
      ok = await PhoneService.launchAppByPackage(known.androidPackage);
      if (!ok && known.urlScheme != null) {
        ok = await PhoneService.openUrl(known.urlScheme!);
      }
    } else {
      ok = await PhoneService.launchAppByLabel(target);
    }
    if (!ok) await speak(s.appNotFound);
  }

  Future<void> _openWebsite(String target) async {
    var key = target.toLowerCase().trim();
    if (key.startsWith('ال')) key = key.substring(2);
    final known = knownApps[key];
    if (known != null && known.urlScheme != null) {
      await speak('${s.openingApp}$target');
      await PhoneService.openUrl(known.urlScheme!);
      return;
    }
    // أي اسم آخر: اعتبره بحثاً في جوجل
    await speak('${s.searchingWeb}$target');
    await PhoneService.webSearch(target);
  }

  // ---------- الميزات ----------

  Future<void> _toggleFeature(ParsedCommand cmd) async {
    final feature = CommandParser.featureFromArg(cmd.arg);
    if (feature == null) {
      await speak(s.didNotUnderstand);
      return;
    }
    switch (feature) {
      case Feature.volumeUp:
        await PhoneService.adjustVolume(up: true);
        await speak(s.volumeUp);
        return;
      case Feature.volumeDown:
        await PhoneService.adjustVolume(up: false);
        await speak(s.volumeDown);
        return;
      case Feature.wifi:
        final enable = cmd.enable ?? true;
        final ok = await PhoneService.setWifi(enable);
        if (ok) {
          await speak((enable ? s.featureOn : s.featureOff) + s.wifi);
        } else {
          await speak(s.featureUnsupported);
          await PhoneService.openWifiSettings();
        }
        return;
      case Feature.bluetooth:
        final enable = cmd.enable ?? true;
        final ok = await PhoneService.setBluetooth(enable);
        if (ok) {
          await speak((enable ? s.featureOn : s.featureOff) + s.bluetooth);
        } else {
          await speak(s.featureUnsupported);
          await PhoneService.openBluetoothSettings();
        }
        return;
      case Feature.flashlight:
        final enable = cmd.enable ?? true;
        final ok = await PhoneService.setFlashlight(enable);
        if (ok) {
          await speak((enable ? s.featureOn : s.featureOff) + s.flashlight);
        } else {
          await speak(s.featureUnsupported);
        }
        return;
      case Feature.mobileData:
        await speak(s.featureUnsupported);
        return;
    }
  }

  // ---------- اللغة وسرعة الكلام ----------

  Future<void> _changeLanguage(String? code) async {
    if (code == null) {
      await speak(s.chooseLanguage);
      final heard = await _listenOnce();
      if (heard == null) return;
      final cmd = CommandParser.parse('غير اللغة $heard');
      if (cmd.langCode == null) {
        await speak(s.didNotUnderstand);
        return;
      }
      code = cmd.langCode;
    }
    await settings.setLanguage(code!);
    await voice.applyLanguage();
    notifyListeners();
    await speak(s.languageChanged);
  }

  Future<void> _setRate(bool faster) async {
    final next = faster
        ? (settings.speechRate + 0.15).clamp(0.3, 1.0)
        : (settings.speechRate - 0.15).clamp(0.3, 1.0);
    await settings.setSpeechRate(next);
    await voice.applyRate();
    await speak(faster ? s.speakingFaster : s.speakingSlower);
  }
}
