import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mubser/screens/permissions_screen.dart';
import 'package:mubser/services/app_controller.dart';
import 'package:mubser/services/contacts_service.dart';
import 'package:mubser/services/permissions_service.dart';
import 'package:mubser/services/update_service.dart';
import 'package:mubser/services/voice_service.dart';
import 'package:permission_handler/permission_handler.dart';

class _FakePermissions extends PermissionsService {
  PermissionStatus contacts = PermissionStatus.denied;
  PermissionStatus microphone = PermissionStatus.permanentlyDenied;
  int contactsRequests = 0;
  int settingsOpens = 0;

  @override
  Future<PermissionStatus> contactsStatus() async => contacts;
  @override
  Future<PermissionStatus> microphoneStatus() async => microphone;
  @override
  Future<PermissionStatus> requestContacts() async {
    contactsRequests++;
    return contacts = PermissionStatus.granted;
  }

  @override
  Future<PermissionStatus> phoneStatus() async => PermissionStatus.granted;
  @override
  Future<bool> accessibilityEnabled() async => false;
  @override
  Future<bool> openSettings() async {
    settingsOpens++;
    return true;
  }
}

class _FakeUpdate extends UpdateService {
  @override
  Future<bool> canInstallPackages() async => true;
}

class _FakeVoice extends VoiceService {
  final spoken = <String>[];
  @override
  Future<void> speak(String text) async => spoken.add(text);
  @override
  Future<void> stopListening() async {}
  @override
  Future<void> stopSpeaking() async {}
}

void main() {
  testWidgets('شاشة الأذونات: حالة وزر لكل إذن ناقص', (tester) async {
    tester.view.physicalSize = const Size(800, 2400);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final permissions = _FakePermissions();
    final voice = _FakeVoice();
    final controller = AppController(
      voice: voice,
      contacts: ContactsService()..seedForTest(const []),
      updateService: _FakeUpdate(),
      permissions: permissions,
    );
    await tester.pumpWidget(
      MaterialApp(home: PermissionsScreen(controller: controller)),
    );
    await tester.pump();
    await tester.pump();

    // تُقرأ العناوين وحالاتها بصوت عالٍ عند الفتح.
    expect(voice.spoken.length, 1);
    expect(voice.spoken.single,
        contains('جِهَاتُ الِاتِّصَالِ: تَحْتَاجُ إِلَى إِذْنٍ'));
    expect(voice.spoken.single,
        contains('الْمِيكْرُوفُونُ: يَحْتَاجُ إِلَى إِذْنٍ'));
    expect(voice.spoken.single,
        contains('إِجْرَاءُ الْمُكَالَمَاتِ: مَسْمُوحٌ بِهِ'));
    expect(voice.spoken.single,
        contains('تَثْبِيتُ التَّحْدِيثَاتِ: مَسْمُوحٌ بِهِ'));
    expect(voice.spoken.single,
        contains('الْفَتْحُ بِزِرِّ الصَّوْتِ: يَحْتَاجُ إِلَى تَفْعِيلٍ'));
    expect(find.text('الإعدادات والأذونات'), findsOneWidget);
    expect(find.text('جهات الاتصال'), findsOneWidget);
    expect(find.text('الميكروفون'), findsOneWidget);
    expect(find.text('إجراء المكالمات'), findsOneWidget);
    expect(find.text('اسمح الآن'), findsOneWidget);
    // الميكروفون مرفوض نهائياً: الزر يفتح إعدادات النظام لا النافذة.
    expect(find.text('افتح إعدادات التطبيق'), findsOneWidget);
    expect(find.text('الفتح بزر الصوت'), findsOneWidget);
    expect(find.text('افتح إمكانية الوصول'), findsOneWidget);

    await tester.tap(find.text('اسمح الآن'));
    await tester.pump();
    await tester.pump();
    expect(permissions.contactsRequests, 1);
    // تغيرت حالة، فتُقرأ من جديد كاملة بالحالة الجديدة.
    expect(voice.spoken.length, 2);
    expect(
        voice.spoken.last, contains('جِهَاتُ الِاتِّصَالِ: مَسْمُوحٌ بِهَا'));

    await tester.tap(find.text('افتح إعدادات التطبيق'));
    await tester.pump();
    expect(permissions.settingsOpens, 1);
  });
}
