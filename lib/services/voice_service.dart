import 'package:flutter_tts/flutter_tts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'settings_service.dart';
import 'text_utils.dart';

/// محرك الصوت: النطق (TTS) + التعرف على الكلام (STT).
/// يلتزم بالتسلسل: توقف النطق قبل الاستماع، حتى لا يتعارض الميكروفون مع السماعة.
///
/// إصلاح v10 — "لم أسمعك بوضوح" كان يظهر دائماً لأن الاستماع كان يفشل بصمت:
/// 1) لغة التعرف كانت ثابتة ar_EG، وإن لم تكن مثبتة على الهاتف يفشل الاستماع
///    فوراً. الآن نختار أفضل لغة عربية مثبتة فعلاً (ar_EG ثم أي ar_* ثم لغة النظام).
/// 2) أي خطأ عابر كان يلغي الاستماع فوراً. الآن نستخدم النتائج الجزئية كبديل،
///    ونمهل المعرّف بعد توقفه حتى تصل نتيجة نهائية متأخرة، ونعيد المحاولة
///    مرة بلغة النظام الافتراضية.
/// 3) رفض إذن الميكروفون كان صامتاً. الآن نفحصه قبل الحلقة ونقول للمستخدم
///    بوضوح، ونفتح إعدادات التطبيق إن كان مرفوضاً نهائياً.
class VoiceService {
  final SettingsService settings;

  VoiceService(this.settings);

  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();

  bool _ttsReady = false;
  bool _sttReady = false;
  bool _isSpeaking = false;
  bool _isListening = false;
  bool _micDenied = false;
  String? _sttLocaleId;

  bool get isSpeaking => _isSpeaking;
  bool get isListening => _isListening;
  bool get sttAvailable => _sttReady;
  bool get micDenied => _micDenied;
  String? get sttLocaleId => _sttLocaleId;

  Future<void> init() async {
    // إعداد النطق حسب اللغة والسرعة والنبرة المحفوظة.
    // كل خطوة محمية: جهاز بلا محرك TTS يجب ألا يوقف التطبيق.
    try {
      await _tts.setLanguage(settings.language.ttsLocale);
      await _tts.setSpeechRate(settings.speechRate);
      await _tts.setPitch(settings.speechPitch);
      await _tts.setVolume(settings.speechVolume);
      await _tts.awaitSpeakCompletion(true);
      _tts.setCompletionHandler(() => _isSpeaking = false);
      _tts.setStartHandler(() => _isSpeaking = true);
      _tts.setErrorHandler((_) => _isSpeaking = false);
      _ttsReady = true;
    } catch (_) {
      _ttsReady = false;
    }

    // حالة إذن الميكروفون (طُلب في main قبل التهيئة)
    try {
      final mic = await Permission.microphone.status;
      _micDenied = mic.isDenied || mic.isPermanentlyDenied;
    } catch (_) {}

    // إعداد التعرف على الكلام
    try {
      _sttReady = await _stt.initialize(
        onStatus: (status) {
          if (status == 'done' || status == 'notListening') {
            _isListening = false;
          }
        },
        onError: (_) => _isListening = false,
      );
      if (_sttReady) await _resolveSttLocale();
    } catch (_) {
      _sttReady = false;
    }
  }

  /// اختيار أفضل لغة تعرف مثبتة على الجهاز للغة الحالية.
  Future<void> _resolveSttLocale() async {
    try {
      final installed = await _stt.locales();
      final system = await _stt.systemLocale();
      _sttLocaleId = pickSttLocaleId(
        settings.language.sttLocale,
        installed.map((l) => l.localeId).toList(),
        system?.localeId,
      );
    } catch (_) {
      _sttLocaleId = null;
    }
  }

  /// تطبيق اللغة الجديدة على النطق والتعرف فوراً.
  Future<void> applyLanguage() async {
    await _tts.setLanguage(settings.language.ttsLocale);
    if (_sttReady) await _resolveSttLocale();
  }

  Future<void> applyRate() async {
    await _tts.setSpeechRate(settings.speechRate);
  }

  Future<void> applyPitch() async {
    await _tts.setPitch(settings.speechPitch);
  }

  Future<void> applyVolume() async {
    await _tts.setVolume(settings.speechVolume);
  }

  /// يطلب إذن الميكروفون إن لم يكن ممنوحاً.
  /// يفتح إعدادات التطبيق إن كان مرفوضاً نهائياً. يرجع true إن كان ممنوحاً.
  Future<bool> ensureMicPermission() async {
    try {
      var status = await Permission.microphone.status;
      if (status.isGranted) {
        _micDenied = false;
        return true;
      }
      if (status.isPermanentlyDenied) {
        _micDenied = true;
        await openAppSettings();
        return false;
      }
      status = await Permission.microphone.request();
      _micDenied = !status.isGranted;
      return status.isGranted;
    } catch (_) {
      return true; // لا نوقف التطبيق إن تعذر فحص الإذن
    }
  }

  /// نطق نص بصوت واضح، وانتظار انتهائه.
  Future<void> speak(String text) async {
    if (!_ttsReady || text.trim().isEmpty) return;
    await stopListening();
    _isSpeaking = true;
    try {
      await _tts.speak(text);
    } catch (_) {
      _isSpeaking = false;
    }
  }

  Future<void> stopSpeaking() async {
    try {
      await _tts.stop();
    } catch (_) {}
    _isSpeaking = false;
  }

  /// استماع مرة واحدة وإرجاع النص المسموع، أو null إذا لم يُسمع شيء.
  /// [timeoutSeconds] أقصى مدة انتظار.
  /// محاولة أولى باللغة المختارة، وإن فشلت محاولة ثانية بلغة النظام الافتراضية.
  Future<String?> listenOnce({int timeoutSeconds = 12}) async {
    if (!_sttReady) return null;
    if (_micDenied) return null;
    await stopSpeaking();
    if (_isListening) return null;

    final heard = await _listenAttempt(timeoutSeconds: timeoutSeconds);
    if (heard != null && heard.trim().isNotEmpty) return heard;
    if (_sttLocaleId != null) {
      final retry = await _listenAttempt(
        timeoutSeconds: timeoutSeconds,
        useLocale: false,
      );
      if (retry != null && retry.trim().isNotEmpty) return retry;
    }
    return null;
  }

  /// محاولة استماع واحدة. تستخدم النتائج الجزئية كبديل إن لم تصل نتيجة نهائية.
  Future<String?> _listenAttempt({
    required int timeoutSeconds,
    bool useLocale = true,
  }) async {
    String? heard;
    String? lastPartial;
    var done = false;
    _isListening = true;
    try {
      await _stt.listen(
        onResult: (SpeechRecognitionResult result) {
          final words = result.recognizedWords.trim();
          if (words.isEmpty) return;
          if (result.finalResult) {
            heard = words;
            done = true;
          } else {
            lastPartial = words;
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: useLocale ? _sttLocaleId : null,
          listenFor: Duration(seconds: timeoutSeconds),
          pauseFor: const Duration(seconds: 4),
          cancelOnError: false,
          partialResults: true,
        ),
      );
      // انتظار النتيجة النهائية أو انتهاء المهلة.
      // بعد توقف المعرّف نمهل ثانيتين فقد تصل نتيجة نهائية متأخرة،
      // وإن لم يبدأ المعرّف أصلاً نخرج بعد 4 ثوانٍ بدلاً من الانتظار كامل المهلة.
      final startTime = DateTime.now();
      final deadline = startTime.add(Duration(seconds: timeoutSeconds + 3));
      var started = false;
      DateTime? stoppedAt;
      while (!done && DateTime.now().isBefore(deadline)) {
        if (_stt.isListening) {
          started = true;
          stoppedAt = null;
        } else if (started) {
          stoppedAt ??= DateTime.now();
          if (DateTime.now().difference(stoppedAt) >
              const Duration(seconds: 2)) {
            break;
          }
        } else if (DateTime.now().difference(startTime) >
            const Duration(seconds: 4)) {
          break; // المعرّف لم يبدأ أصلاً
        }
        await Future.delayed(const Duration(milliseconds: 200));
      }
    } catch (_) {
      heard = null;
    } finally {
      await stopListening();
    }
    if (heard != null && heard!.trim().isNotEmpty) return heard;
    return lastPartial;
  }

  Future<void> stopListening() async {
    if (_isListening || _stt.isListening) {
      try {
        await _stt.stop();
      } catch (_) {}
    }
    _isListening = false;
  }

  void dispose() {
    _stt.cancel();
    _tts.stop();
  }
}
