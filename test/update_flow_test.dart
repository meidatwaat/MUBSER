import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mubser/screens/home_screen.dart';
import 'package:mubser/services/app_controller.dart';
import 'package:mubser/services/contacts_service.dart';
import 'package:mubser/services/update_service.dart';
import 'package:mubser/services/voice_service.dart';

class FakeVoice extends VoiceService {
  FakeVoice({this.available = true});

  final bool available;
  final spoken = <String>[];
  int listenCalls = 0;
  bool blockListening = false;
  Completer<String?>? _pendingListen;

  @override
  bool get sttAvailable => available;
  @override
  Future<void> init() async {}
  @override
  Future<bool> ensureMicPermission() async => true;
  @override
  Future<void> speak(String text) async => spoken.add(text);
  @override
  Future<String?> listenOnce({int timeoutSeconds = 12}) {
    listenCalls++;
    if (!blockListening) return Future.value();
    _pendingListen = Completer<String?>();
    return _pendingListen!.future;
  }

  @override
  Future<void> stopListening() async {
    _pendingListen?.complete(null);
    _pendingListen = null;
  }

  @override
  Future<void> stopSpeaking() async {}
}

class FakeUpdate extends UpdateService {
  ({UpdateInfo? info, bool error}) result = (info: null, error: false);
  Completer<void>? gate;
  int checkCalls = 0;
  bool canInstall = true;
  bool downloadOk = true;
  bool settingsOpened = false;
  final downloaded = <String>[];

  @override
  Future<({UpdateInfo? info, bool error})> checkForUpdate() async {
    checkCalls++;
    await gate?.future;
    return result;
  }

  @override
  Future<bool> canInstallPackages() async => canInstall;

  @override
  Future<void> openInstallSettings() async => settingsOpened = true;

  @override
  Future<bool> downloadAndInstall(
    String apkUrl, {
    void Function(int received, int total)? onProgress,
  }) async {
    downloaded.add(apkUrl);
    onProgress?.call(50, 100);
    onProgress?.call(100, 100);
    return downloadOk;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeVoice voice;
  late FakeUpdate update;
  late AppController c;

  AppController makeController(FakeVoice v) => AppController(
        voice: v,
        contacts: ContactsService()..seedForTest(const []),
        updateService: update,
      );

  setUp(() {
    voice = FakeVoice();
    update = FakeUpdate();
    c = makeController(voice);
  });

  Future<void> flush() async {
    for (var i = 0; i < 10; i++) {
      await Future<void>.delayed(Duration.zero);
    }
  }

  test('بلا تحديث أو بخطأ شبكة: لا زر ولا كلام ولا تنزيل', () async {
    await c.checkForUpdateOnLaunch();
    expect(c.availableUpdate, isNull);
    update.result = (info: null, error: true);
    await c.checkForUpdateOnLaunch();
    expect(c.availableUpdate, isNull);
    expect(voice.spoken, isEmpty);
    expect(update.downloaded, isEmpty);
  });

  test('نسخة أحدث: إعلان مرة واحدة وبلا تنزيل قبل الضغط', () async {
    voice.blockListening = true;
    unawaited(c.startVoiceLoop());
    await flush();
    update.result = (
      info: const UpdateInfo(tag: 'v1.0.8+9', apkUrl: 'https://x/MUBSER.apk'),
      error: false,
    );
    await c.checkForUpdateOnLaunch();
    await flush();
    await c.checkForUpdateOnLaunch();
    await flush();

    expect(c.availableUpdate?.tag, 'v1.0.8+9');
    expect(update.downloaded, isEmpty, reason: 'لا تنزيل قبل ضغطة الزر');
    expect(
      voice.spoken.where((t) => t.contains('يُوجَدُ تَحْدِيثٌ جَدِيدٌ')).length,
      1,
    );
    expect(
      voice.spoken
          .where((t) =>
              t ==
              'السَّلَامُ عَلَيْكُمْ وَرَحْمَةُ اللهِ وَبَرَكَاتُهُ، أَنَا مُسَاعِدُكَ، جَاهِزٌ')
          .length,
      1,
      reason: 'لا تتكرر التحية عند الاستئناف',
    );
    await c.stopVoiceLoop();
  });

  test('ضغطة الزر: تنزيل مع تقدم ثم مثبّت أندرويد', () async {
    update.result = (
      info: const UpdateInfo(tag: 'v1.0.8+9', apkUrl: 'https://x/MUBSER.apk'),
      error: false,
    );
    await c.checkForUpdateOnLaunch();
    await c.installAvailableUpdate();
    expect(update.downloaded, ['https://x/MUBSER.apk']);
    expect(c.status, contains('شَاشَةَ التَّثْبِيتِ'));
    expect(c.updateRunning, isFalse);
    expect(c.updateProgress, isNull);
  });

  test('حارس التكرار: فحصان متزامنان لا يتكرران', () async {
    update.gate = Completer<void>();
    final first = c.checkForUpdateOnLaunch();
    await flush();
    await c.checkForUpdateOnLaunch();
    expect(update.checkCalls, 1);
    update.gate!.complete();
    await first;
    expect(update.checkCalls, 1);
    expect(c.updateRunning, isFalse);
  });

  testWidgets('الزر مخفي بلا تحديث ويظهر برقم النسخة معه', (tester) async {
    final v = FakeVoice(available: false);
    final controller = makeController(v);
    await tester.pumpWidget(
      MaterialApp(home: HomeScreen(controller: controller)),
    );
    await tester.pump();
    expect(find.byIcon(Icons.settings), findsOneWidget);
    expect(find.textContaining('تحديث البرنامج'), findsNothing);
    expect(find.byIcon(Icons.system_update), findsNothing);

    update.result = (
      info: const UpdateInfo(tag: 'v1.0.8+9', apkUrl: 'https://x/MUBSER.apk'),
      error: false,
    );
    await controller.checkForUpdateOnLaunch();
    await tester.pump();
    expect(find.text('تحديث البرنامج 1.0.8'), findsOneWidget);
    expect(update.downloaded, isEmpty);

    await tester.tap(find.text('تحديث البرنامج 1.0.8'));
    await tester.pump();
    await tester.pump();
    expect(update.downloaded, ['https://x/MUBSER.apk']);
  });
}
