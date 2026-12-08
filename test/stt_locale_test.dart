import 'package:flutter_test/flutter_test.dart';
import 'package:mubser/services/text_utils.dart';

void main() {
  group('pickSttLocaleId — اختيار لغة التعرف المتاحة على الجهاز', () {
    test('يرجع اللغة المطلوبة إن كانت مثبتة', () {
      expect(
        pickSttLocaleId('ar_EG', ['en_US', 'ar_EG', 'ar_SA'], 'en_US'),
        'ar_EG',
      );
    });

    test('يرجع أي لغة عربية مثبتة إن لم تكن ar_EG موجودة', () {
      expect(
        pickSttLocaleId('ar_EG', ['en_US', 'ar_SA'], 'en_US'),
        'ar_SA',
      );
    });

    test('يرجع لغة النظام إن لم توجد لغة عربية', () {
      expect(
        pickSttLocaleId('ar_EG', ['en_US', 'fr_FR'], 'en_US'),
        'en_US',
      );
    });

    test('يرجع أول لغة مثبتة إن لم توجد عربية ولا لغة نظام', () {
      expect(
        pickSttLocaleId('ar_EG', ['fr_FR', 'de_DE'], 'en_US'),
        'fr_FR',
      );
    });

    test('يرجع null إن لم تكن هناك لغات مثبتة إطلاقاً', () {
      expect(pickSttLocaleId('ar_EG', [], 'en_US'), isNull);
    });
  });
}
