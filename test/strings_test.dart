import 'package:flutter_test/flutter_test.dart';
import 'package:mubser/l10n/strings.dart';
import 'package:mubser/services/text_utils.dart';

void main() {
  test('تحية الفتح بنفس الكلمات، فصحى مشكّلة', () {
    expect(const Strings().welcome,
        'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللهِ وَبَرَكَاتُهُ، أَنَا مُسَاعِدُكَ، جَاهِزٌ');
    expect(normalizeArabic(const Strings().welcome),
        normalizeArabic('السلام عليكم ورحمة الله وبركاته، أنا مساعدك، جاهز'));
  });

  test('رسالة إذن جهات الاتصال تدل على أيقونة الإعدادات', () {
    final text = const Strings().contactsPermissionNeeded;
    expect(text, contains('جِهَاتُ الِاتِّصَالِ غَيْرُ مُتَاحَةٍ'));
    expect(text, contains('أَيْقُونَةَ الْإِعْدَادَاتِ'));
    expect(const Strings().settingsAndPermissions, 'الإعدادات والأذونات');
  });

  test('أمثلة محمد: تحدث، نعم أم لا، حسنا سأتصل', () {
    const s = Strings();
    expect(s.listening, contains('تَحَدَّثْ'));
    expect(s.confirmCallHint, contains('نَعَمْ أَمْ لَا'));
    expect(s.calling, startsWith('حَسَنًا، سَأَتَّصِلُ'));
    expect(s.spokenNumbered(1), 'رَقْمُ وَاحِدٍ');
    expect(s.spokenNumbered(2), 'رَقْمُ اثْنَيْنِ');
  });

  test('كل المنطوق فصيح مشكّل، بلا كلمة عامية واحدة', () {
    const dialect = {
      'مش',
      'مفيش',
      'حاضر',
      'هقفل',
      'هتصل',
      'لازم',
      'تاني',
      'خلصت',
      'خلص',
      'مين',
      'ايوه',
      'كده',
      'كدا',
      'عاوز',
      'عايز',
      'اللي',
      'وبعدين',
      'تمام',
      'لغيت',
      'عندك',
      'شغاله',
      'تعلية',
      'تعليه',
      'ارجع',
      'كمل',
      'هات',
      'دلوقتي',
      'علشان',
      'عشان',
      'ايه',
    };
    final diacritic = RegExp(r'[ً-ٰٟ]');
    for (final spoken in const Strings().allSpoken) {
      expect(diacritic.allMatches(spoken).length, greaterThanOrEqualTo(3),
          reason: 'تشكيل ناقص: $spoken');
      final words = normalizeArabic(spoken)
          .replaceAll(RegExp(r'[^ء-ي ]'), ' ')
          .split(' ')
          .where((w) => w.isNotEmpty);
      for (final word in words) {
        expect(dialect, isNot(contains(word)),
            reason: 'كلمة عامية «$word» في: $spoken');
      }
    }
  });

  test('قراءة الإعدادات: كل عنوان وحالته', () {
    final text = const Strings().settingsReadout(
      contacts: true,
      microphone: false,
      phone: true,
      install: false,
      volumeLaunch: false,
    );
    expect(text, contains('جِهَاتُ الِاتِّصَالِ: مَسْمُوحٌ بِهَا'));
    expect(text, contains('الْمِيكْرُوفُونُ: يَحْتَاجُ إِلَى إِذْنٍ'));
    expect(text, contains('إِجْرَاءُ الْمُكَالَمَاتِ: مَسْمُوحٌ بِهِ'));
    expect(text, contains('تَثْبِيتُ التَّحْدِيثَاتِ: يَحْتَاجُ إِلَى إِذْنٍ'));
    expect(text,
        contains('الْفَتْحُ بِزِرِّ الصَّوْتِ: يَحْتَاجُ إِلَى تَفْعِيلٍ'));
  });
}
