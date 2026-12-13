import 'package:flutter_test/flutter_test.dart';
import 'package:mubser/l10n/strings.dart';

void main() {
  test('welcome — تحية الفتح قصيرة ولا تسرد القائمة كلها', () {
    final ar = const Strings('ar').welcome;
    expect(ar, contains('السلام عليكم'));
    expect(ar, contains('أنا مساعدك'));
    expect(ar, contains('جاهز'));
    // لا يسرد أوامر القائمة عند الفتح
    expect(ar, isNot(contains('افتح قائمة الاتصال')));
    expect(ar, isNot(contains('واتساب')));
    final en = const Strings('en').welcome;
    expect(en, isNot(contains('open the contacts')));
  });

  test('contactsPermissionNeeded — يرشد المستخدم لإعدادات الإذن', () {
    final ar = const Strings('ar').contactsPermissionNeeded;
    expect(ar, contains('جهات الاتصال'));
    expect(ar, contains('الإعدادات'));
  });
}
