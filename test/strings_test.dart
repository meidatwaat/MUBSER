import 'package:flutter_test/flutter_test.dart';
import 'package:mubser/l10n/strings.dart';

void main() {
  test('تحية الفتح بالضبط فقط', () {
    expect(const Strings().welcome,
        'السلام عليكم ورحمة الله وبركاته، أنا مساعدك، جاهز');
  });
  test('رسالة إذن جهات الاتصال صريحة وبلا خيار إعدادات', () {
    final text = const Strings().contactsPermissionNeeded;
    expect(text, contains('جهات الاتصال مش متاحة'));
    expect(text, isNot(contains('افتح الإعدادات')));
  });
}
