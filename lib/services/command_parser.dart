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

    // «كمل» أولاً حتى تعمل أثناء قراءة القائمة.
    if (text == 'كمل' ||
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

    if (text.startsWith('اتصل ') || text.startsWith('كلم ')) {
      var rest = text.substring(text.indexOf(' ') + 1).trim();
      if (rest.startsWith('ب ')) {
        rest = rest.substring(2).trim();
      } else if (rest.startsWith('علي ')) {
        rest = rest.substring(4).trim();
      } else if (text.startsWith('اتصل ') &&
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
