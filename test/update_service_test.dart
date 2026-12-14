import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mubser/services/update_service.dart';

/// عميل HTTP وهمي يرد بجسم وحالة ثابتين.
class _FakeHttpClient extends http.BaseClient {
  final int status;
  final String body;
  _FakeHttpClient(this.status, this.body);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    return http.StreamedResponse(
      Stream.value(utf8.encode(body)),
      status,
    );
  }
}

const _releaseJson = '''
{"tag_name": "v1.0.2+3", "assets": [
  {"name": "MUBSER.apk",
   "browser_download_url": "https://github.com/meidatwaat/MUBSER/releases/download/v1.0.2+3/MUBSER.apk"}
]}''';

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

    test('أي رفع مستقبلي بعد 1.0.6+7 يُكتشف', () {
      expect(isNewerVersion('v1.0.6+8', '1.0.6', 7), isTrue);
      expect(isNewerVersion('v1.0.7+8', '1.0.6', 7), isTrue);
      expect(isNewerVersion('v1.1.0+20', '1.0.6+7', 0), isTrue);
      expect(isNewerVersion('v1.0.6+7', '1.0.6', 7), isFalse);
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

    test('يفضّل MUBSER.apk على أي APK آخر', () {
      final info = parseLatestRelease({
        'tag_name': 'v1.0.7+8',
        'assets': [
          {'name': 'other.apk', 'browser_download_url': 'https://x/other.apk'},
          {
            'name': 'MUBSER.apk',
            'browser_download_url': 'https://x/MUBSER.apk'
          },
        ],
      });
      expect(info!.apkUrl, 'https://x/MUBSER.apk');
    });

    test('يرجع null إن لم يوجد ملف APK', () {
      expect(
        parseLatestRelease({
          'tag_name': 'v1.0.1+2',
          'assets': [
            {
              'name': 'notes.txt',
              'browser_download_url': 'https://x/notes.txt'
            },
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

  group('checkForUpdate — قرار التحديث كاملاً', () {
    test('يكتشف إصداراً أحدث ويرجع رابطه', () async {
      final service = UpdateService(
        httpClient: _FakeHttpClient(200, _releaseJson),
        installedVersion: () async => (version: '1.0.1', buildNumber: 2),
      );
      final check = await service.checkForUpdate();
      expect(check.error, isFalse);
      expect(check.info, isNotNull);
      expect(check.info!.tag, 'v1.0.2+3');
    });

    test('لا يعتبر نفس الإصدار تحديثاً', () async {
      final service = UpdateService(
        httpClient: _FakeHttpClient(200, _releaseJson),
        installedVersion: () async => (version: '1.0.2', buildNumber: 3),
      );
      final check = await service.checkForUpdate();
      expect(check.error, isFalse);
      expect(check.info, isNull);
    });

    test('خطأ الشبكة يرجع error: true ولا يرمي استثناء', () async {
      final service = UpdateService(
        httpClient: _FakeHttpClient(404, 'not found'),
        installedVersion: () async => (version: '1.0.1', buildNumber: 2),
      );
      final check = await service.checkForUpdate();
      expect(check.error, isTrue);
      expect(check.info, isNull);
    });
  });
}
