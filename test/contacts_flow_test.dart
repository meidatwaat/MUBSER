import 'package:flutter_test/flutter_test.dart';
import 'package:mubser/services/app_controller.dart';
import 'package:mubser/services/contacts_service.dart';
import 'package:mubser/services/voice_service.dart';

class FakeVoice extends VoiceService {
  final spoken = <String>[];
  final queue = <String?>[];
  void Function()? onEmpty;
  @override
  bool get sttAvailable => true;
  @override
  Future<void> init() async {}
  @override
  Future<bool> ensureMicPermission() async => true;
  @override
  Future<void> speak(String text) async => spoken.add(text);
  @override
  Future<String?> listenOnce({int timeoutSeconds = 12}) async {
    if (queue.isEmpty) {
      onEmpty?.call();
      return null;
    }
    return queue.removeAt(0);
  }

  @override
  Future<void> stopListening() async {}
  @override
  Future<void> stopSpeaking() async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeVoice voice;
  late ContactsService contacts;
  late List<String> calls;
  late AppController c;
  int closes = 0;

  setUp(() {
    voice = FakeVoice();
    contacts = ContactsService()
      ..seedForTest(const [
        VoiceContact(name: 'أحمد علي', phone: '0111'),
        VoiceContact(name: 'أحمد محمد', phone: '0122'),
        VoiceContact(name: 'فاطمة حسن', phone: '0133'),
      ]);
    calls = [];
    closes = 0;
    c = AppController(
      voice: voice,
      contacts: contacts,
      makeCall: (phone) async {
        calls.add(phone);
        return true;
      },
      closeApp: () async => closes++,
    );
  });

  test('التحية بالضبط ثم الاستماع والاتصال باسم مجرد', () async {
    voice.queue.add('فاطمة');
    voice.onEmpty = () => c.voiceLoopRunning = false;
    await c.startVoiceLoop();
    expect(voice.spoken.first,
        'السلام عليكم ورحمة الله وبركاته، أنا مساعدك، جاهز');
    expect(voice.spoken, contains('وجدت الشخص فاطمة حسن'));
    expect(calls, ['0133']);
  });

  test('ابحث عن واتصل بـ', () async {
    await c.handleCommand('ابحث عن فاطمة');
    await c.handleCommand('اتصل بـ فاطمة حسن');
    expect(calls, ['0133', '0133']);
  });

  test('لا نتيجة: لم أجد، بلا اتصال ولا بحث إنترنت', () async {
    await c.handleCommand('ابحث عن حالة الطقس');
    expect(voice.spoken.last, 'لم أجد هذا الاسم في جهات اتصالك');
    expect(calls, isEmpty);
  });

  test('أمر خارج النطاق لا يتصل بأحد', () async {
    await c.handleCommand('افتح يوتيوب');
    expect(voice.spoken.last, contains('جهات الاتصال وأتصل فقط'));
    expect(calls, isEmpty);
  });

  test('عدة نتائج مرقمة ثم اختيار بالرقم', () async {
    await c.handleCommand('ابحث عن أحمد');
    expect(voice.spoken.last, contains('1: أحمد علي'));
    expect(voice.spoken.last, contains('2: أحمد محمد'));
    expect(calls, isEmpty);
    await c.handleCommand('رقم اتنين');
    expect(calls, ['0122']);
  });

  test('عدة نتائج ثم اختيار بالاسم', () async {
    await c.handleCommand('أحمد');
    await c.handleCommand('أحمد علي');
    expect(calls, ['0111']);
  });

  test('ابحث عن بدون اسم يسأل ثم يقبل الاسم', () async {
    await c.handleCommand('ابحث عن');
    expect(voice.spoken.last, 'ابحث عن مين؟');
    await c.handleCommand('فاطمة');
    expect(calls, ['0133']);
  });

  test('افتح قائمة الاتصال', () async {
    var opened = false;
    c.onOpenContactsRequest = () => opened = true;
    await c.handleCommand('افتح قائمة الاتصال');
    expect(opened, isTrue);
    expect(voice.spoken.last, 'فتحت قائمة الاتصال');
  });

  test('اقرأ القائمة 10 ثم كمل ثم اختيار', () async {
    contacts.seedForTest([
      for (var i = 1; i <= 12; i++)
        VoiceContact(
          name: 'شخص ${i.toString().padLeft(2, '0')}',
          phone: '010$i',
        ),
    ]);
    await c.handleCommand('اقرأ القائمة');
    expect(voice.spoken.last, contains('10: شخص 10'));
    expect(voice.spoken.last, isNot(contains('شخص 11')));
    await c.handleCommand('كمل');
    expect(voice.spoken.last, contains('1: شخص 11'));
    expect(voice.spoken.last, contains('2: شخص 12'));
    await c.handleCommand('2');
    expect(calls, ['01012']);
  });
  test('اقفل مبصر يودّع ويقفل، وافتح الإعدادات يطلب الشاشة', () async {
    var settings = 0;
    c.onOpenSettingsRequest = () => settings++;
    await c.handleCommand('افتح الإعدادات');
    expect(settings, 1);
    expect(calls, isEmpty);

    await c.handleCommand('اقفل مبصر');
    expect(voice.spoken.last, 'حاضر، هقفل مبصر');
    expect(closes, 1);
    expect(c.voiceLoopRunning, isFalse);
  });
}
