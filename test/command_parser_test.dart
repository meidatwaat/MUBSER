import 'package:flutter_test/flutter_test.dart';
import 'package:mubser/services/command_parser.dart';
import 'package:mubser/services/text_utils.dart';

void main() {
  group('تطبيع العربية', () {
    test('توحيد الألف والتاء المربوطة والتشكيل', () {
      expect(normalizeArabic('أحمد'), 'احمد');
      expect(normalizeArabic('فاطمة'), 'فاطمه');
      expect(normalizeArabic('مُحَمَّد'), 'محمد');
      expect(normalizeArabic('ليلى'), 'ليلي');
    });

    test('مطابقة الأسماء بالاحتواء', () {
      expect(nameMatches('احمد', 'أحمد محمد'), isTrue);
      expect(nameMatches('فاطمه', 'فاطمة علي'), isTrue);
      expect(nameMatches('محمد', 'أحمد'), isFalse);
    });

    test('ليفنشتاين', () {
      expect(levenshtein('احمد', 'احمد'), 0);
      expect(levenshtein('احمد', 'احم'), 1);
      expect(levenshtein('', 'abc'), 3);
    });
  });

  group('فهم الأوامر — عربي', () {
    test('اتصل باسم', () {
      final c = CommandParser.parse('اتصل بأحمد محمد');
      expect(c.intent, Intent.callContact);
      expect(c.arg, 'احمد محمد');
    });

    test('اتصل بـ مع ألف مقصورة', () {
      final c = CommandParser.parse('اتصل بفاطمة');
      expect(c.intent, Intent.callContact);
      expect(c.arg, 'فاطمه');
    });

    test('قراءة رسائل واتساب', () {
      expect(
        CommandParser.parse('اقرأ رسائل الواتساب').intent,
        Intent.readWhatsapp,
      );
      expect(
        CommandParser.parse('اقرا رسايل الواتساب').intent,
        Intent.readWhatsapp,
      );
    });

    test('فتح واتساب', () {
      expect(
        CommandParser.parse('افتح الواتساب').intent,
        Intent.openWhatsapp,
      );
    });

    test('فتح تطبيق معروف', () {
      final c = CommandParser.parse('افتح يوتيوب');
      expect(c.intent, Intent.openApp);
      expect(c.arg, 'يوتيوب');
    });

    test('فتح موقع غير معروف -> بحث', () {
      final c = CommandParser.parse('افتح موقع الجزيرة');
      expect(c.intent, Intent.openWebsite);
    });

    test('بحث في النت', () {
      final c = CommandParser.parse('ابحث عن حالة الطقس');
      expect(c.intent, Intent.searchWeb);
      expect(c.arg, 'حاله الطقس');
    });

    test('تشغيل الواي فاي', () {
      final c = CommandParser.parse('شغل الواي فاي');
      expect(c.intent, Intent.toggleFeature);
      expect(c.enable, isTrue);
      expect(CommandParser.featureFromArg(c.arg), Feature.wifi);
    });

    test('إطفاء البلوتوث', () {
      final c = CommandParser.parse('اطفي البلوتوث');
      expect(c.intent, Intent.toggleFeature);
      expect(c.enable, isFalse);
      expect(CommandParser.featureFromArg(c.arg), Feature.bluetooth);
    });

    test('تشغيل الكشاف', () {
      final c = CommandParser.parse('افتح الكشاف');
      expect(c.intent, Intent.toggleFeature);
      expect(CommandParser.featureFromArg(c.arg), Feature.flashlight);
    });

    test('رفع الصوت وخفضه', () {
      expect(
        CommandParser.parse('ارفع الصوت').arg,
        'volumeUp',
      );
      expect(
        CommandParser.parse('وطي الصوت').arg,
        'volumeDown',
      );
    });

    test('تغيير اللغة', () {
      final c = CommandParser.parse('غير اللغة للإنجليزية');
      expect(c.intent, Intent.changeLanguage);
      expect(c.langCode, 'en');
    });

    test('تكلم أسرع / أبطأ', () {
      expect(CommandParser.parse('تكلم أسرع').intent, Intent.setRate);
      expect(CommandParser.parse('تكلم أبطأ').intent, Intent.setRate);
    });

    test('مساعدة', () {
      expect(CommandParser.parse('مساعدة').intent, Intent.help);
    });

    test('الساعة والتاريخ', () {
      expect(CommandParser.parse('الساعة كام').intent, Intent.time);
      expect(CommandParser.parse('النهاردة ايه').intent, Intent.date);
    });

    test('أمر غير مفهوم', () {
      expect(
        CommandParser.parse('كلام عشوائي بلا معنى').intent,
        Intent.unknown,
      );
    });
  });

  group('أوامر v13 — جهات الاتصال وواتساب', () {
    test('افتح قائمة الاتصال', () {
      expect(
        CommandParser.parse('افتح قائمة الاتصال').intent,
        Intent.listContacts,
      );
      expect(
        CommandParser.parse('افتح جهات الاتصال').intent,
        Intent.listContacts,
      );
      expect(
        CommandParser.parse('دفتر الهاتف').intent,
        Intent.listContacts,
      );
    });

    test('افتح الواتس اب بمسافة', () {
      expect(
        CommandParser.parse('افتح الواتس اب').intent,
        Intent.openWhatsapp,
      );
      expect(
        CommandParser.parse('افتح الواتساب').intent,
        Intent.openWhatsapp,
      );
      expect(
        CommandParser.parse('شغل الواتساب').intent,
        Intent.openWhatsapp,
      );
    });

    test('اقرأ القائمة', () {
      expect(
        CommandParser.parse('اقرأ القائمة').intent,
        Intent.readContacts,
      );
      expect(
        CommandParser.parse('اقرأ جهات الاتصال').intent,
        Intent.readContacts,
      );
    });

    test('انهي المكالمة', () {
      expect(
        CommandParser.parse('انهي المكالمة').intent,
        Intent.endCall,
      );
      expect(
        CommandParser.parse('اقفل المكالمة').intent,
        Intent.endCall,
      );
    });

    test('رسائل واتساب غير المقروءة', () {
      expect(
        CommandParser.parse('اقرأ رسائل الواتساب غير المقروءة').intent,
        Intent.readUnreadWhatsapp,
      );
    });

    test('أسماء واتساب', () {
      expect(
        CommandParser.parse('اقرأ أسماء الواتساب').intent,
        Intent.readWhatsappSenders,
      );
    });

    test('ابحث في الواتساب عن شخص', () {
      final c = CommandParser.parse('ابحث في الواتساب عن أحمد');
      expect(c.intent, Intent.searchWhatsappContact);
      expect(c.arg, 'احمد');
    });

    test('ابحث عن بدون اسم يسأل أولاً', () {
      expect(CommandParser.parse('ابحث عن').intent, Intent.searchContact);
    });

    test('افتح اليوتيوب بأداة التعريف', () {
      final c = CommandParser.parse('افتح اليوتيوب');
      expect(c.intent, Intent.openApp);
      expect(c.arg, 'يوتيوب');
    });
  });

  group('فهم الأوامر — English', () {
    test('call by name', () {
      final c = CommandParser.parse('call Ahmed Mohamed');
      expect(c.intent, Intent.callContact);
      expect(c.arg, 'ahmed mohamed');
    });

    test('read whatsapp', () {
      expect(
        CommandParser.parse('read WhatsApp messages').intent,
        Intent.readWhatsapp,
      );
    });

    test('open app', () {
      final c = CommandParser.parse('open YouTube');
      expect(c.intent, Intent.openApp);
      expect(c.arg, 'youtube');
    });

    test('toggle wifi', () {
      final c = CommandParser.parse('turn on wifi');
      expect(c.intent, Intent.toggleFeature);
      expect(c.enable, isTrue);
      expect(CommandParser.featureFromArg(c.arg), Feature.wifi);
    });

    test('change language', () {
      final c = CommandParser.parse('change language to Arabic');
      expect(c.intent, Intent.changeLanguage);
      expect(c.langCode, 'ar');
    });

    test('speak faster', () {
      expect(CommandParser.parse('speak faster').intent, Intent.setRate);
    });
  });
}
