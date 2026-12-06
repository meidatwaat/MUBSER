import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_recognition_result.dart';
import 'package:speech_to_text/speech_to_text.dart';

import 'settings_service.dart';

/// محرك الصوت: النطق (TTS) + التعرف على الكلام (STT).
/// يلتزم بالتسلسل: توقف النطق قبل الاستماع، حتى لا يتعارض الميكروفون مع السماعة.
class VoiceService {
  final SettingsService settings;

  VoiceService(this.settings);

  final FlutterTts _tts = FlutterTts();
  final SpeechToText _stt = SpeechToText();

  bool _ttsReady = false;
  bool _sttReady = false;
  bool _isSpeaking = false;
  bool _isListening = false;

  bool get isSpeaking => _isSpeaking;
  bool get isListening => _isListening;
  bool get sttAvailable => _sttReady;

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
    } catch (_) {
      _sttReady = false;
    }
  }

  /// تطبيق اللغة الجديدة على النطق فوراً.
  Future<void> applyLanguage() async {
    await _tts.setLanguage(settings.language.ttsLocale);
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
  Future<String?> listenOnce({int timeoutSeconds = 12}) async {
    if (!_sttReady) return null;
    await stopSpeaking();
    if (_isListening) return null;

    String? heard;
    var done = false;
    _isListening = true;
    try {
      await _stt.listen(
        onResult: (SpeechRecognitionResult result) {
          if (result.finalResult && result.recognizedWords.trim().isNotEmpty) {
            heard = result.recognizedWords.trim();
            done = true;
          }
        },
        listenOptions: SpeechListenOptions(
          localeId: settings.language.sttLocale,
          listenFor: Duration(seconds: timeoutSeconds),
          pauseFor: const Duration(seconds: 3),
          cancelOnError: true,
          partialResults: false,
        ),
      );
      // انتظار النتيجة أو انتهاء المهلة
      final deadline =
          DateTime.now().add(Duration(seconds: timeoutSeconds + 2));
      while (!done && DateTime.now().isBefore(deadline)) {
        if (!_isListening && heard == null) break;
        await Future.delayed(const Duration(milliseconds: 200));
        if (_stt.isNotListening && heard == null) break;
      }
    } catch (_) {
      heard = null;
    } finally {
      await stopListening();
    }
    return heard;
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
