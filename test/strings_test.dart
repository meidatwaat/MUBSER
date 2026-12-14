import 'package:flutter_test/flutter_test.dart';
import 'package:mubser/l10n/strings.dart';

void main() {
  test('تحية الفتح بالضبط فقط', () {
    expect(const Strings().welcome,
        'السلام عليكم ورحمة الله وبركاته، أنا مساعدك، جاهز');
  });
  test('رسالة إذن جهات الاتصال تدل على أيقونة الإعدادات', () {
    final text = const Strings().contactsPermissionNeeded;
    expect(text, contains('جهات الاتصال مش متاحة'));
    expect(text, contains('أيقونة الإعدادات'));
    expect(const Strings().settingsAndPermissions, 'الإعدادات والأذونات');
  });
}
