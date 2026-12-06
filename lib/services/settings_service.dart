import 'dart:io';
import 'package:shared_preferences/shared_preferences.dart';

/// لغات واجهة مُبصر المتاحة.
/// المفتاح هو رمز اللغة المستخدم في TTS والتعرف على الكلام.
class AppLanguage {
  final String code; // ar, en, fr...
  final String ttsLocale; // ar-EG, en-US...
  final String sttLocale; // ar_EG, en_US...
  final String nameAr; // الاسم بالعربية
  final String nameNative; // الاسم بلغته

  const AppLanguage({
    required this.code,
    required this.ttsLocale,
    required this.sttLocale,
    required this.nameAr,
    required this.nameNative,
  });
}

const List<AppLanguage> supportedLanguages = [
  AppLanguage(
    code: 'ar',
    ttsLocale: 'ar-EG',
    sttLocale: 'ar_EG',
    nameAr: 'العربية',
    nameNative: 'العربية',
  ),
  AppLanguage(
    code: 'en',
    ttsLocale: 'en-US',
    sttLocale: 'en_US',
    nameAr: 'الإنجليزية',
    nameNative: 'English',
  ),
  AppLanguage(
    code: 'fr',
    ttsLocale: 'fr-FR',
    sttLocale: 'fr_FR',
    nameAr: 'الفرنسية',
    nameNative: 'Français',
  ),
  AppLanguage(
    code: 'es',
    ttsLocale: 'es-ES',
    sttLocale: 'es_ES',
    nameAr: 'الإسبانية',
    nameNative: 'Español',
  ),
  AppLanguage(
    code: 'de',
    ttsLocale: 'de-DE',
    sttLocale: 'de_DE',
    nameAr: 'الألمانية',
    nameNative: 'Deutsch',
  ),
  AppLanguage(
    code: 'tr',
    ttsLocale: 'tr-TR',
    sttLocale: 'tr_TR',
    nameAr: 'التركية',
    nameNative: 'Türkçe',
  ),
  AppLanguage(
    code: 'ur',
    ttsLocale: 'ur-PK',
    sttLocale: 'ur_PK',
    nameAr: 'الأردية',
    nameNative: 'اردو',
  ),
  AppLanguage(
    code: 'fa',
    ttsLocale: 'fa-IR',
    sttLocale: 'fa_IR',
    nameAr: 'الفارسية',
    nameNative: 'فارسی',
  ),
  AppLanguage(
    code: 'hi',
    ttsLocale: 'hi-IN',
    sttLocale: 'hi_IN',
    nameAr: 'الهندية',
    nameNative: 'हिन्दी',
  ),
];

AppLanguage languageForCode(String code) {
  return supportedLanguages.firstWhere(
    (l) => l.code == code,
    orElse: () => supportedLanguages.first,
  );
}

/// إعدادات التطبيق — تُحفظ محلياً وتُدار بالصوت أيضاً.
class SettingsService {
  static const _kLang = 'language_code';
  static const _kRate = 'speech_rate';
  static const _kPitch = 'speech_pitch';
  static const _kVolume = 'speech_volume';
  static const _kFirstRun = 'first_run_done';

  late SharedPreferences _prefs;
  bool _ready = false;

  /// لغة التطبيق الحالية (افتراضياً: لغة الهاتف).
  String languageCode = 'ar';

  /// سرعة النطق 0.3 - 1.0 (الافتراضي 0.5 — أوضح للمكفوفين).
  double speechRate = 0.5;

  /// نبرة الصوت 0.5 - 2.0.
  double speechPitch = 1.0;

  /// مستوى صوت النطق 0.0 - 1.0.
  double speechVolume = 1.0;

  bool get isReady => _ready;

  AppLanguage get language => languageForCode(languageCode);

  Future<void> load() async {
    _prefs = await SharedPreferences.getInstance();
    // الافتراضي: لغة الهاتف (مثلاً ar_EG -> ar)
    final deviceLang = Platform.localeName.split('_').first.toLowerCase();
    languageCode = _prefs.getString(_kLang) ??
        (supportedLanguages.any((l) => l.code == deviceLang)
            ? deviceLang
            : 'ar');
    speechRate = _prefs.getDouble(_kRate) ?? 0.5;
    speechPitch = _prefs.getDouble(_kPitch) ?? 1.0;
    speechVolume = _prefs.getDouble(_kVolume) ?? 1.0;
    _ready = true;
  }

  Future<void> setLanguage(String code) async {
    languageCode = code;
    await _prefs.setString(_kLang, code);
  }

  Future<void> setSpeechRate(double v) async {
    speechRate = v.clamp(0.3, 1.0);
    await _prefs.setDouble(_kRate, speechRate);
  }

  Future<void> setSpeechPitch(double v) async {
    speechPitch = v.clamp(0.5, 2.0);
    await _prefs.setDouble(_kPitch, speechPitch);
  }

  Future<void> setSpeechVolume(double v) async {
    speechVolume = v.clamp(0.0, 1.0);
    await _prefs.setDouble(_kVolume, speechVolume);
  }

  bool get isFirstRun => _prefs.getBool(_kFirstRun) != true;

  Future<void> markFirstRunDone() async {
    await _prefs.setBool(_kFirstRun, true);
  }
}
