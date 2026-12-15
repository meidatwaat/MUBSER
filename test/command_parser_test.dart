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
    test('مطابقة الأسماء', () {
      expect(nameMatches('احمد', 'أحمد محمد'), isTrue);
      expect(nameMatches('محمد', 'أحمد'), isFalse);
    });
  });

  group('جهات الاتصال فقط', () {
    test('اسم مجرد', () {
      final c = CommandParser.parse('أحمد محمد');
      expect(c.intent, Intent.bareName);
      expect(c.arg, 'احمد محمد');
    });
    test('ابحث عن اسم — جهات اتصال لا إنترنت', () {
      final c = CommandParser.parse('ابحث عن حالة الطقس');
      expect(c.intent, Intent.searchContact);
      expect(c.arg, 'حاله الطقس');
    });
    test('ابحث عن بدون اسم يسأل', () {
      expect(CommandParser.parse('ابحث عن').intent, Intent.searchPrompt);
      expect(CommandParser.parse('اتصل').intent, Intent.searchPrompt);
    });
    test('اتصل بـ / ب / ملتصقة', () {
      expect(CommandParser.parse('اتصل بـ أحمد').arg, 'احمد');
      expect(CommandParser.parse('اتصل ب أحمد').arg, 'احمد');
      expect(CommandParser.parse('اتصل بأحمد محمد').arg, 'احمد محمد');
      expect(CommandParser.parse('كلم فاطمة').intent, Intent.callContact);
      // العامية في الإدخال فقط: النطق فصيح، والفهم يقبل «هتصل».
      expect(CommandParser.parse('هتصل بأحمد محمد').arg, 'احمد محمد');
      expect(CommandParser.parse('هتصل ب فاطمة').intent, Intent.callContact);
      expect(CommandParser.parse('هتصل').intent, Intent.searchPrompt);
    });
    test('القائمة والقراءة وكمل', () {
      expect(CommandParser.parse('افتح قائمة الاتصال').intent,
          Intent.listContacts);
      expect(CommandParser.parse('اقرأ القائمة').intent, Intent.readContacts);
      expect(CommandParser.parse('كمل').intent, Intent.continueReading);
    });
    test('باقي الخيارات معطلة', () {
      for (final text in [
        'افتح واتساب',
        'افتح يوتيوب',
        'شغل الواي فاي',
        'اطفي البلوتوث',
        'افتح الكشاف',
        'ارفع الصوت',
        'غير اللغة للإنجليزية',
        'مساعدة',
      ]) {
        expect(CommandParser.parse(text).intent, Intent.unsupported,
            reason: text);
      }
    });
    test('اقفل مبصر وافتح الإعدادات قبل الأسماء', () {
      for (final text in ['اقفل مبصر', 'أغلق المُبصر', 'اقفل التطبيق']) {
        expect(CommandParser.parse(text).intent, Intent.closeApp, reason: text);
      }
      for (final text in ['افتح الإعدادات', 'الاعدادات', 'افتح اعدادات']) {
        expect(CommandParser.parse(text).intent, Intent.openSettings,
            reason: text);
      }
    });
    test('انهاء المكالمة وصيغ التأكيد', () {
      for (final text in [
        'انهاء المكالمة',
        'إنهاء المكالمة',
        'انهي المكالمة',
        'اقفل المكالمة'
      ]) {
        expect(CommandParser.parse(text).intent, Intent.endCall, reason: text);
      }
      expect(parseConfirmation('أيوه'), isTrue);
      expect(parseConfirmation('نعم'), isTrue);
      expect(parseConfirmation('تمام'), isTrue);
      expect(parseConfirmation('هتصل'), isTrue);
      expect(parseConfirmation('حاضر'), isTrue);
      expect(parseConfirmation('لا'), isFalse);
      expect(parseConfirmation('الغي'), isFalse);
      expect(parseConfirmation('أحمد'), isNull);
    });
    test('اختيار بالرقم كلاماً ورقماً', () {
      expect(parseChoiceNumber('2'), 2);
      expect(parseChoiceNumber('٢'), 2);
      expect(parseChoiceNumber('رقم اتنين'), 2);
      expect(parseChoiceNumber('الثالث'), 3);
      expect(parseChoiceNumber('أحمد'), isNull);
    });
  });
}
