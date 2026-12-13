import 'text_utils.dart';

/// الأوامر الصوتية التي يفهمها مُبصر (عربي + إنجليزي).
/// هذا الملف Dart خالص (بدون أي اعتماد على Flutter) ليسهل اختباره.
enum Intent {
  callContact, // اتصل بـ <اسم>
  listContacts, // افتح قائمة الاتصال / اعرض جهات الاتصال
  searchContact, // ابحث عن <اسم> في جهات الاتصال (أو اسأل عن الاسم)
  readContacts, // اقرأ القائمة / اقرأ جهات الاتصال
  endCall, // انهي المكالمة / اقفل المكالمة
  readWhatsapp, // اقرأ رسائل واتساب
  readWhatsappSenders, // اقرأ أسماء الواتساب
  readUnreadWhatsapp, // اقرأ رسائل واتساب غير المقروءة
  searchWhatsappContact, // ابحث في الواتساب عن <اسم>
  openWhatsapp, // افتح واتساب
  openApp, // افتح <تطبيق>
  openWebsite, // افتح موقع <اسم> / افتح يوتيوب
  searchWeb, // ابحث عن <شيء> / دور على
  toggleFeature, // شغل/اطفي الواي فاي، البلوتوث، الكشاف، البيانات، الصوت
  changeLanguage, // غير اللغة لـ <لغة>
  setRate, // تكلم أسرع / أبطأ
  checkUpdate, // حدّث التطبيق / فيه تحديث؟
  help, // المساعدة / ايه اللي تقدر تعمله
  repeat, // عيد / كرر
  goHome, // الرئيسية / رجوع
  time, // الساعة كام
  date, // النهاردة ايه / التاريخ
  openSettings, // افتح الإعدادات
  unknown,
}

class ParsedCommand {
  final Intent intent;
  final String? arg; // الاسم / التطبيق / موضوع البحث
  final bool? enable; // للتشغيل/الإيقاف
  final String? langCode; // لتغيير اللغة: ar, en, fr...

  const ParsedCommand(this.intent, {this.arg, this.enable, this.langCode});

  @override
  String toString() =>
      'ParsedCommand($intent, arg=$arg, enable=$enable, lang=$langCode)';
}

/// أسماء الميزات التي يمكن تشغيلها/إيقافها بالصوت.
enum Feature { wifi, bluetooth, flashlight, mobileData, volumeUp, volumeDown }

const Map<String, Feature> _featureKeywords = {
  'واي فاي': Feature.wifi,
  'وايفاي': Feature.wifi,
  'wifi': Feature.wifi,
  'wi-fi': Feature.wifi,
  'الواي فاي': Feature.wifi,
  'بلوتوث': Feature.bluetooth,
  'bluetooth': Feature.bluetooth,
  'البلوتوث': Feature.bluetooth,
  'كشاف': Feature.flashlight,
  'الكشاف': Feature.flashlight,
  'فلاش': Feature.flashlight,
  'الفلاش': Feature.flashlight,
  'flashlight': Feature.flashlight,
  'torch': Feature.flashlight,
  'بيانات': Feature.mobileData,
  'البيانات': Feature.mobileData,
  'data': Feature.mobileData,
  'mobile data': Feature.mobileData,
};

/// تطبيقات معروفة: اسم -> (اسم الحزمة على أندرويد، رابط بديل).
const Map<String, ({String androidPackage, String? urlScheme})>
    knownApps = {
  'يوتيوب': (
    androidPackage: 'com.google.android.youtube',
    urlScheme: 'https://www.youtube.com',
  ),
  'youtube': (
    androidPackage: 'com.google.android.youtube',
    urlScheme: 'https://www.youtube.com',
  ),
  'واتساب': (
    androidPackage: 'com.whatsapp',
    urlScheme: 'https://wa.me/',
  ),
  'whatsapp': (
    androidPackage: 'com.whatsapp',
    urlScheme: 'https://wa.me/',
  ),
  'فيسبوك': (
    androidPackage: 'com.facebook.katana',
    urlScheme: 'https://www.facebook.com',
  ),
  'facebook': (
    androidPackage: 'com.facebook.katana',
    urlScheme: 'https://www.facebook.com',
  ),
  'خرائط': (
    androidPackage: 'com.google.android.apps.maps',
    urlScheme: 'https://maps.google.com',
  ),
  'maps': (
    androidPackage: 'com.google.android.apps.maps',
    urlScheme: 'https://maps.google.com',
  ),
  'جوجل': (
    androidPackage: 'com.google.android.googlequicksearchbox',
    urlScheme: 'https://www.google.com',
  ),
  'google': (
    androidPackage: 'com.google.android.googlequicksearchbox',
    urlScheme: 'https://www.google.com',
  ),
  'كاميرا': (
    androidPackage: 'com.android.camera',
    urlScheme: null,
  ),
  'camera': (
    androidPackage: 'com.android.camera',
    urlScheme: null,
  ),
  'كروم': (
    androidPackage: 'com.android.chrome',
    urlScheme: 'https://www.google.com',
  ),
  'chrome': (
    androidPackage: 'com.android.chrome',
    urlScheme: 'https://www.google.com',
  ),
  'تيك توك': (
    androidPackage: 'com.zhiliaoapp.musically',
    urlScheme: 'https://www.tiktok.com',
  ),
  'tiktok': (
    androidPackage: 'com.zhiliaoapp.musically',
    urlScheme: 'https://www.tiktok.com',
  ),
  'انستجرام': (
    androidPackage: 'com.instagram.android',
    urlScheme: 'https://www.instagram.com',
  ),
  'instagram': (
    androidPackage: 'com.instagram.android',
    urlScheme: 'https://www.instagram.com',
  ),
};

/// اللغات التي يمكن التبديل إليها بالصوت: كلمة -> رمز اللغة.
const Map<String, String> languageKeywords = {
  'عربي': 'ar',
  'العربية': 'ar',
  'arabic': 'ar',
  'انجليزي': 'en',
  'انجليزية': 'en',
  'الإنجليزية': 'en',
  'english': 'en',
  'فرنسي': 'fr',
  'الفرنسية': 'fr',
  'french': 'fr',
  'اسباني': 'es',
  'spanish': 'es',
  'الماني': 'de',
  'german': 'de',
  'تركي': 'tr',
  'turkish': 'tr',
  'اوردو': 'ur',
  'urdu': 'ur',
  'فارسي': 'fa',
  'persian': 'fa',
  'هندي': 'hi',
  'hindi': 'hi',
};

class CommandParser {
  static ParsedCommand parse(String rawText) {
    final text = rawText.trim();
    // "الواتس اب" (بمسافة) و"whats app" يعاملان مثل "الواتساب"
    final n = normalizeArabic(text)
        .replaceAll('الواتس اب', 'الواتساب')
        .replaceAll('whats app', 'whatsapp');

    // --- تحديث التطبيق ---
    if (_containsAny(n, [
      'حدث التطبيق',
      'تحقق من التحديث',
      'فيه تحديث',
      'تحديث التطبيق',
      'check for update',
      'update app',
      'update the app',
    ])) {
      return const ParsedCommand(Intent.checkUpdate);
    }

    // --- مساعدة ---
    if (_containsAny(n, [
      'مساعده',
      'مساعدة',
      'ايه اللي تقدر تعمله',
      'ماذا تستطيع',
      'help',
      'what can you do',
    ])) {
      return const ParsedCommand(Intent.help);
    }

    // --- كرر ---
    if (_containsAny(n, ['عيد', 'كرر', 'قول تاني', 'repeat', 'say again'])) {
      return const ParsedCommand(Intent.repeat);
    }

    // --- الرئيسية ---
    if (_containsAny(n, ['الرئيسيه', 'رجوع', 'home', 'main menu', 'go home'])) {
      return const ParsedCommand(Intent.goHome);
    }

    // --- الساعة / التاريخ ---
    if (_containsAny(n, ['الساعه كام', 'كم الساعه', 'what time', 'time is it'])) {
      return const ParsedCommand(Intent.time);
    }
    if (_containsAny(n, ['النهارده ايه', 'التاريخ', 'what date', "what's the date"])) {
      return const ParsedCommand(Intent.date);
    }

    // --- تغيير اللغة ---
    if (n.contains('غير اللغه') ||
        n.contains('بدل اللغه') ||
        n.contains('change language') ||
        n.contains('switch language')) {
      for (final e in languageKeywords.entries) {
        if (n.contains(normalizeArabic(e.key))) {
          return ParsedCommand(Intent.changeLanguage, langCode: e.value);
        }
      }
      return const ParsedCommand(Intent.changeLanguage);
    }
    // "تكلم عربي / speak english" بدون كلمة "غير"
    if (n.startsWith('تكلم ') || n.startsWith('speak ')) {
      for (final e in languageKeywords.entries) {
        if (n.contains(normalizeArabic(e.key))) {
          return ParsedCommand(Intent.changeLanguage, langCode: e.value);
        }
      }
    }

    // --- سرعة الكلام ---
    if (_containsAny(n, ['تكلم اسرع', 'اتكلم اسرع', 'speak faster'])) {
      return const ParsedCommand(Intent.setRate, arg: 'faster');
    }
    if (_containsAny(n, ['تكلم ابطا', 'اتكلم ابطا', 'speak slower'])) {
      return const ParsedCommand(Intent.setRate, arg: 'slower');
    }

    // --- إنهاء المكالمة (قبل تشغيل/إيقاف الميزات: "اقفل" كلمة إيقاف) ---
    if (_containsAny(n, [
      'انهي المكالمه',
      'انهاء المكالمه',
      'اقفل المكالمه',
      'end call',
      'hang up',
    ])) {
      return const ParsedCommand(Intent.endCall);
    }

    // --- واتساب: الرسائل غير المقروءة (قبل القراءة العامة) ---
    if (n.contains(normalizeArabic('غير المقروءة')) &&
        _containsAny(n, ['واتساب', 'whatsapp', 'رسايل'])) {
      return const ParsedCommand(Intent.readUnreadWhatsapp);
    }

    // --- واتساب: قراءة أسماء المرسلين ---
    if (_containsAny(n, [
      'اقرا اسماء الواتساب',
      'اسماء الواتساب',
      'read whatsapp names',
      'whatsapp names',
      'whatsapp senders',
    ])) {
      return const ParsedCommand(Intent.readWhatsappSenders);
    }

    // --- واتساب: قراءة الرسائل ---
    if (_containsAny(n, [
      'اقرا رسايل الواتساب',
      'اقرا رسائل الواتساب',
      'اقرا الواتساب',
      'رسايل الواتساب',
      'رسائل الواتساب',
      'read whatsapp messages',
      'whatsapp messages',
      'read my whatsapp',
    ])) {
      return const ParsedCommand(Intent.readWhatsapp);
    }

    // --- واتساب: فتح التطبيق ---
    if (_containsAny(n, [
      'افتح الواتساب',
      'شغل الواتساب',
      'open whatsapp',
    ])) {
      return const ParsedCommand(Intent.openWhatsapp);
    }

    // --- واتساب: ابحث عن شخص وافتح محادثته ---
    final waSearchMatch = RegExp(
      r'^(ابحث في الواتساب عن|دور في الواتساب علي|ابحث في واتساب عن)\s+(.+)$',
    ).firstMatch(n);
    if (waSearchMatch != null) {
      final name = waSearchMatch.group(2)!.trim();
      if (name.isNotEmpty) {
        return ParsedCommand(Intent.searchWhatsappContact, arg: name);
      }
    }

    // --- جهات الاتصال: قراءة القائمة بصوت عالٍ (قبل عرض القائمة) ---
    if (_containsAny(n, [
      'اقرا القايمه',
      'اقرا قايمه الاتصال',
      'اقرا جهات الاتصال',
      'اقرا الاسماء',
      'اقرا قايمه الاسماء',
      'read contacts list',
      'read the contacts',
    ])) {
      return const ParsedCommand(Intent.readContacts);
    }

    // --- جهات الاتصال: فتح القائمة ---
    if (_containsAny(n, [
      'افتح قايمه الاتصال',
      'قايمه الاتصال',
      'افتح جهات الاتصال',
      'اعرض جهات الاتصال',
      'جهات الاتصال',
      'الاسماء',
      'دفتر الهاتف',
      'دفتر التليفون',
      'مين عندي',
      'show contacts',
      'list contacts',
      'open contacts',
      'contacts',
    ])) {
      return const ParsedCommand(Intent.listContacts);
    }

    // --- "ابحث عن" بدون اسم: اسأل عن الاسم أولاً ---
    if (n == 'ابحث عن' || n == 'دور علي' || n == 'ابحث' || n == 'دور') {
      return const ParsedCommand(Intent.searchContact);
    }

    // --- اتصال: "اتصل بـ <اسم>" / "اتصل ب <اسم>" / "call <name>" ---
    // ملاحظة: الباء قد تكون ملتصقة بالاسم (بأحمد) أو منفصلة (ب أحمد)
    final callMatch = RegExp(
      r'^(اتصل بـ?|اتصلي بـ?|call|اتصل)\s*(.+)$',
    ).firstMatch(n);
    if (callMatch != null) {
      final name = callMatch.group(2)!.trim();
      if (name.isNotEmpty) {
        return ParsedCommand(Intent.callContact, arg: name);
      }
    }

    // --- تشغيل/إيقاف ميزة ---
    final onOff = _parseToggle(n);
    if (onOff != null) return onOff;

    // --- الإعدادات ---
    if (_containsAny(n, ['افتح الاعدادات', 'الاعدادات', 'open settings', 'settings'])) {
      return const ParsedCommand(Intent.openSettings);
    }

    // --- بحث في النت ---
    final searchMatch = RegExp(
      r'^(ابحث عن|دور علي|دور على|ابحث|search for|search|google)\s+(.+)$',
    ).firstMatch(n);
    if (searchMatch != null) {
      return ParsedCommand(Intent.searchWeb, arg: searchMatch.group(2)!.trim());
    }

    // --- فتح تطبيق / موقع: "افتح <شيء>" / "open <thing>" ---
    final openMatch = RegExp(r'^(افتح|شغل|open|launch)\s+(.+)$').firstMatch(n);
    if (openMatch != null) {
      final target = openMatch.group(2)!.trim();
      var key = normalizeArabic(target);
      // "اليوتيوب" -> "يوتيوب": أداة التعريف لا تغيّر التطبيق
      if (key.startsWith('ال')) key = key.substring(2);
      if (knownApps.containsKey(key)) {
        return ParsedCommand(Intent.openApp, arg: key);
      }
      // موقع ويب معروف بالاسم (فيسبوك، يوتيوب...) أو أي اسم آخر -> بحث/موقع
      return ParsedCommand(Intent.openWebsite, arg: target);
    }

    return const ParsedCommand(Intent.unknown);
  }

  /// "شغل الواي فاي" / "اطفي البلوتوث" / "ارفع الصوت" / "وطي الصوت"
  static ParsedCommand? _parseToggle(String n) {
    // الصوت: رفع/خفض (أوامر خاصة بلا شغل/اطفي)
    if (n.contains('الصوت') || n.contains('volume') || n.contains('صوت')) {
      if (_containsAny(n, ['ارفع', 'علي', 'زود', 'up', 'louder', 'raise'])) {
        return const ParsedCommand(Intent.toggleFeature, arg: 'volumeUp');
      }
      if (_containsAny(n, ['وطي', 'نزل', 'قلل', 'down', 'lower', 'quieter'])) {
        return const ParsedCommand(Intent.toggleFeature, arg: 'volumeDown');
      }
    }

    final isOn = _containsAny(n, [
      'شغل',
      'افتح',
      'فعل',
      'turn on',
      'enable',
      'switch on',
    ]);
    final isOff = _containsAny(n, [
      'اطفي',
      'اطفئ',
      'اقفل',
      'اوقف',
      'turn off',
      'disable',
      'switch off',
    ]);
    if (!isOn && !isOff) return null;

    for (final e in _featureKeywords.entries) {
      if (n.contains(normalizeArabic(e.key))) {
        return ParsedCommand(
          Intent.toggleFeature,
          arg: e.key,
          enable: isOn,
        );
      }
    }
    return null;
  }

  static bool _containsAny(String text, List<String> needles) {
    for (final needle in needles) {
      if (text.contains(normalizeArabic(needle))) return true;
    }
    return false;
  }

  /// يحوّل اسم الميزة (arg) إلى Feature.
  static Feature? featureFromArg(String? arg) {
    if (arg == null) return null;
    if (arg == 'volumeUp') return Feature.volumeUp;
    if (arg == 'volumeDown') return Feature.volumeDown;
    return _featureKeywords[normalizeArabic(arg)];
  }
}
