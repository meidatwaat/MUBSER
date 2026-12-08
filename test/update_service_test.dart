import 'package:flutter_test/flutter_test.dart';
import 'package:mubser/services/update_service.dart';

void main() {
  group('isNewerVersion — مقارنة وسم الإصدار بالمثبت', () {
    test('نسخة أحدث في x.y.z تُكتشف', () {
      expect(isNewerVersion('v1.0.1+2', '1.0.0', 1), isTrue);
      expect(isNewerVersion('v1.1.0', '1.0.9', 5), isTrue);
      expect(isNewerVersion('v2.0.0', '1.9.9', 9), isTrue);
    });

    test('رفع رقم البناء فقط يُكتشف', () {
      expect(isNewerVersion('v1.0.0+2', '1.0.0', 1), isTrue);
    });

    test('نفس الإصدار أو أقدم لا يُعتبر تحديثاً', () {
      expect(isNewerVersion('v1.0.0+1', '1.0.0', 1), isFalse);
      expect(isNewerVersion('v1.0.0+1', '1.0.0', 2), isFalse);
      expect(isNewerVersion('v1.0.0', '1.0.1', 0), isFalse);
      expect(isNewerVersion('v0.9.9', '1.0.0', 1), isFalse);
    });

    test('الوسم بدون v يعمل أيضاً', () {
      expect(isNewerVersion('1.0.2', '1.0.1', 0), isTrue);
    });
  });

  group('parseLatestRelease — استخراج رابط الـ APK من رد GitHub', () {
    test('يستخرج الوسم ورابط أول ملف APK', () {
      final info = parseLatestRelease({
        'tag_name': 'v1.0.1+2',
        'assets': [
          {
            'name': 'MUBSER.apk',
            'browser_download_url':
                'https://github.com/meidatwaat/MUBSER/releases/download/v1.0.1+2/MUBSER.apk',
          },
          {'name': 'notes.txt', 'browser_download_url': 'https://x/notes.txt'},
        ],
      });
      expect(info, isNotNull);
      expect(info!.tag, 'v1.0.1+2');
      expect(info.apkUrl, contains('MUBSER.apk'));
    });

    test('يرجع null إن لم يوجد ملف APK', () {
      expect(
        parseLatestRelease({
          'tag_name': 'v1.0.1+2',
          'assets': [
            {'name': 'notes.txt', 'browser_download_url': 'https://x/notes.txt'},
          ],
        }),
        isNull,
      );
    });

    test('يرجع null إن لم يوجد وسم أو أصول', () {
      expect(parseLatestRelease({'assets': []}), isNull);
      expect(parseLatestRelease({'tag_name': 'v1.0.1+2'}), isNull);
    });
  });
}
