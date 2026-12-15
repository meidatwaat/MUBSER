import 'text_utils.dart';

/// نوايا مُبصر في نسخة جهات الاتصال فقط.
/// لا توجد نية لبحث الإنترنت أو واتساب أو التطبيقات أو خصائص الهاتف.
enum Intent {
  /// «ابحث عن X» — بحث في جهات الاتصال فقط.
  searchContact,

  /// «اتصل بـ X» / «كلم X».
  callContact,

  /// اسم مجرد، أو اختيار بالرقم/الاسم أثناء انتظار اختيار.
  bareName,

  /// «ابحث عن» أو «اتصل» بدون اسم — نسأل: ابحث عن مين؟
  searchPrompt,

  /// «افتح قائمة الاتصال».
  listContacts,

  /// «اقرأ القائمة».
  readContacts,

  /// «كمل».
  continueReading,

  /// «اقفل مبصر».
  closeApp,

  /// «افتح الإعدادات» — شاشة الإعدادات والأذونات داخل التطبيق.
  openSettings,

  /// «انهاء المكالمة».
  endCall,

  /// أمر خارج النطاق الحالي (واتساب، تطبيقات، إعدادات...).
  unsupported,

  unknown,
}

class ParsedCommand {
  final Intent intent;
  final String? arg;
  const ParsedCommand(this.intent, {this.arg});
}

/// فهم الكلام العربي الطبيعي لخيار واحد: البحث في جهات الاتصال والاتصال.
class CommandParser {
  static const _unsupportedWords = [
    'واتساب',
    'واتس اب',
    'يوتيوب',
    'فيسبوك',
    'جوجل',
    'الانترنت',
    'النت',
    'الواي فاي',
    'واي فاي',
    'بلوتوث',
    'كشاف',
    'بيانات الهاتف',
    'غير اللغه',
    'حدث التطبيق',
    'مساعده',
    'الساعه',
  ];

  static ParsedCommand parse(String raw) {
    // إزالة التطويل (بـ) وعلامات الترقيم قبل التطبيع.
    final cleaned = raw.replaceAll('ـ', '').replaceAll(
          RegExp(r'[؟?!.،,:;؛"]'),
          ' ',
        );
    final text = normalizeArabic(cleaned);
    if (text.isEmpty) return const ParsedCommand(Intent.unknown);

    // «اقفل مبصر» و«افتح الإعدادات» قبل أي شيء، حتى لا يتحولا
    // لاسم شخص أو أمر خارج النطاق.
    if (RegExp(
      r'^(اقفل|اغلق|سكر|قفل|اخرج من|انهي|وقف)( لي)? (المبصر|مبصر|التطبيق|البرنامج)$',
    ).hasMatch(text)) {
      return const ParsedCommand(Intent.closeApp);
    }
    if (text.contains('اعدادات')) {
      return const ParsedCommand(Intent.openSettings);
    }
    if (RegExp(
      r'^(انهاء|انهي|اقفل|اغلق|خلص|افصل|وقف)( لي)? (المكالمه|مكالمه|الخط|الاتصال)$',
    ).hasMatch(text)) {
      return const ParsedCommand(Intent.endCall);
    }

    // «كمل» أولاً حتى تعمل أثناء قراءة القائمة.
    if (text == 'كمل' ||
        text == 'اكمل' ||
        text.startsWith('اكمل ') ||
        text == 'التالي' ||
        text == 'more' ||
        text == 'next' ||
        text.startsWith('كمل ')) {
      return const ParsedCommand(Intent.continueReading);
    }

    final mentionsContacts = text.contains('قايمه الاتصال') ||
        text.contains('جهات الاتصال') ||
        text.contains('دفتر الهاتف') ||
        text.contains('القايمه');

    if (text.contains('اقرا') && mentionsContacts) {
      return const ParsedCommand(Intent.readContacts);
    }
    if (mentionsContacts) {
      return const ParsedCommand(Intent.listContacts);
    }

    // أوامر خارج خيار جهات الاتصال لا تتحول أبداً لبحث إنترنت
    // ولا تُطابَق تقريبياً مع اسم شخص.
    if (_unsupportedWords.any(text.contains) ||
        text.startsWith('افتح ') ||
        text.startsWith('شغل ') ||
        text.startsWith('اطفي ') ||
        text.startsWith('اقفل ') ||
        text.startsWith('ارفع ') ||
        text.startsWith('وطي ') ||
        text.startsWith('خفض ') ||
        text.startsWith('انهي ') ||
        text.startsWith('تكلم ') ||
        text == 'النهارده ايه') {
      return const ParsedCommand(Intent.unsupported);
    }

    if (const {
      'ابحث',
      'ابحث عن',
      'دور',
      'دور علي',
      'اتصل',
      'اتصل ب',
      'هتصل',
      'هاتصل',
      'هتصل ب',
      'كلم',
    }.contains(text)) {
      return const ParsedCommand(Intent.searchPrompt);
    }

    final search = RegExp(
      r'^(?:ابحث عن|ابحث|دور علي|دور عن|فتش عن)\s+(.+)$',
    ).firstMatch(text);
    if (search != null) {
      return ParsedCommand(Intent.searchContact, arg: search.group(1));
    }

    // العامية مقبولة في الإدخال وإن كان النطق فصيحاً: «هتصل بأحمد».
    if (text.startsWith('اتصل ') ||
        text.startsWith('هتصل ') ||
        text.startsWith('هاتصل ') ||
        text.startsWith('كلم ')) {
      var rest = text.substring(text.indexOf(' ') + 1).trim();
      if (rest.startsWith('ب ')) {
        rest = rest.substring(2).trim();
      } else if (rest.startsWith('علي ')) {
        rest = rest.substring(4).trim();
      } else if (!text.startsWith('كلم ') &&
          rest.startsWith('ب') &&
          rest.length > 1) {
        // «اتصل بأحمد» بعد إزالة التطويل تصبح «اتصل باحمد».
        rest = rest.substring(1).trim();
      }
      if (rest.isEmpty) return const ParsedCommand(Intent.searchPrompt);
      return ParsedCommand(Intent.callContact, arg: rest);
    }

    // أي كلام آخر هو اسم شخص نبحث عنه في جهات الاتصال فقط.
    return ParsedCommand(Intent.bareName, arg: text);
  }
}

/// اختيار بالرقم من الكلام: 2، ٢، «رقم اتنين»، «الثاني»...
int? parseChoiceNumber(String raw) {
  var text = normalizeArabic(raw.replaceAll('ـ', ''));
  const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
  const easternDigits = '۰۱۲۳۴۵۶۷۸۹';
  for (var i = 0; i < 10; i++) {
    text = text
        .replaceAll(arabicDigits[i], '$i')
        .replaceAll(easternDigits[i], '$i');
  }
  final digit = RegExp(r'\d+').firstMatch(text);
  if (digit != null) return int.tryParse(digit.group(0)!);

  const words = {
    'واحد': 1,
    'واحده': 1,
    'الاول': 1,
    'اول': 1,
    'اتنين': 2,
    'اثنين': 2,
    'اثنان': 2,
    'اثنتين': 2,
    'اثنات': 2,
    'الثانيه': 2,
    'الاولي': 1,
    'الثاني': 2,
    'تاني': 2,
    'تلاته': 3,
    'ثلاثه': 3,
    'الثالث': 3,
    'تالت': 3,
    'اربعه': 4,
    'الرابع': 4,
    'رابع': 4,
    'خمسه': 5,
    'الخامس': 5,
    'سته': 6,
    'السادس': 6,
    'سبعه': 7,
    'السابع': 7,
    'تمانيه': 8,
    'ثمانيه': 8,
    'الثامن': 8,
    'تسعه': 9,
    'التاسع': 9,
    'عشره': 10,
    'العاشر': 10,
  };
  for (final word in text.split(' ')) {
    final value = words[word];
    if (value != null) return value;
  }
  return null;
}

/// رد التأكيد: true لأيوه وصيغها، false للا والإلغاء، null لغير ذلك.
bool? parseConfirmation(String raw) {
  final text = normalizeArabic(
    raw.replaceAll('ـ', '').replaceAll(RegExp(r'[؟?!.،,:;؛"]'), ' '),
  );
  if (text.isEmpty) return null;
  if (isCancelWord(text)) return false;
  const yes = {
    'ايوه',
    'اه',
    'نعم',
    'اتصل',
    'كلم',
    'تمام',
    'ماشي',
    'صح',
    'موافق',
    'يالا',
    'يلا',
    'اتصل بيه',
    'اتصل به',
    'كلمه',
    'اوكي',
    'حسنا',
    'اجل',
    'نعم اتصل',
    'هتصل',
    'هاتصل',
    'هتصل بيه',
    'هتصل به',
    'حاضر',
  };
  if (yes.contains(text)) return true;
  final words = text.split(' ');
  if (words.any((w) => const {'ايوه', 'نعم', 'تمام', 'ماشي'}.contains(w))) {
    return true;
  }
  if (text.startsWith('اتصل') ||
      text.startsWith('هتصل') ||
      text.startsWith('هاتصل') ||
      text.startsWith('كلم')) {
    return true;
  }
  return null;
}

/// كلمة إلغاء أثناء التأكيد أو اختيار الخط.
bool isCancelWord(String raw) {
  final text = normalizeArabic(
    raw.replaceAll('ـ', '').replaceAll(RegExp(r'[؟?!.،,:;؛"]'), ' '),
  );
  const no = {
    'لا',
    'لأ',
    'الغي',
    'الغاء',
    'الغيه',
    'بلاش',
    'مش عاوز',
    'مش عايز',
    'لا شكرا',
    'وقف',
    'خلاص',
  };
  return no.contains(text) ||
      text.startsWith('الغي ') ||
      text.startsWith('لا ');
}

/// هل الكلام المسموع (مطبّعاً) يسمي شركة هذا الخط؟ الاسم كما يعرضه
/// الهاتف قد يكون لاتينياً («Vodafone EG») والمستخدم يقوله بالعربية
/// («فودافون»)، فنطابق الاسم نفسه وأسماء الشركات المعروفة بصورتيها.
/// اسم الشركة نفسه يبقى كما هو في النطق والشاشة؛ هذه مطابقة إدخال فقط.
bool lineLabelMatches(String heardNormalized, String label) {
  final name = normalizeArabic(label);
  if (name.isEmpty) return false;
  if (heardNormalized.contains(name)) return true;
  // كلمة مميزة من الاسم (ليست رقم شريحة عاماً) تكفي.
  for (final word in name.split(' ')) {
    if (word.length > 2 &&
        !const {'sim', 'eg', 'egypt', 'شريحه', 'خط'}.contains(word) &&
        heardNormalized.contains(word)) {
      return true;
    }
  }
  const aliases = {
    'vodafone': ['فودافون', 'فودافون مصر'],
    'orange': ['اورانج', 'اورنج', 'أورانج'],
    'etisalat': ['اتصالات'],
    'e&': ['اتصالات'],
    'telecom egypt': ['المصريه للاتصالات', 'وي'],
    'we': ['وي'],
  };
  for (final entry in aliases.entries) {
    if (name.contains(entry.key) &&
        entry.value.any((a) => heardNormalized.contains(normalizeArabic(a)))) {
      return true;
    }
  }
  return false;
}
