import 'package:flutter_test/flutter_test.dart';
import 'package:mubser/services/app_controller.dart';
import 'package:mubser/services/contacts_service.dart';
import 'package:mubser/services/permissions_service.dart';
import 'package:mubser/services/phone_service.dart';
import 'package:mubser/services/voice_service.dart';
import 'package:permission_handler/permission_handler.dart';

class FakePhone extends PhoneService {
  List<CallLine> lines = const [CallLine(id: 'sim1', label: 'فودافون')];
  final calls = <String>[];
  final lineIds = <String?>[];
  bool inCall = false;
  int ends = 0;
  int fronts = 0;
  @override
  Future<List<CallLine>> callLines() async => lines;
  @override
  Future<bool> placeCall(String phone, {CallLine? line}) async {
    calls.add(phone);
    lineIds.add(line?.id);
    return true;
  }

  @override
  Future<bool> endCall() async {
    ends++;
    inCall = false;
    return true;
  }

  @override
  Future<bool> isInCall() async => inCall;
  @override
  Future<void> bringToFront() async => fronts++;
}

class FakePermissions extends PermissionsService {
  PermissionStatus phone = PermissionStatus.granted;
  @override
  Future<PermissionStatus> phoneStatus() async => phone;
  @override
  Future<PermissionStatus> requestPhone() async => phone;
}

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
  late FakePhone fakePhone;
  late FakePermissions fakePermissions;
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
    fakePhone = FakePhone();
    calls = fakePhone.calls;
    fakePermissions = FakePermissions();
    closes = 0;
    c = AppController(
      voice: voice,
      contacts: contacts,
      phone: fakePhone,
      permissions: fakePermissions,
      callPollInterval: const Duration(milliseconds: 1),
      callStartTimeout: const Duration(milliseconds: 5),
      closeApp: () async => closes++,
    );
  });

  test('التحية بالضبط ثم الاستماع والاتصال باسم مجرد', () async {
    voice.queue.addAll(['فاطمة', 'أيوه']);
    voice.onEmpty = () => c.voiceLoopRunning = false;
    await c.startVoiceLoop();
    expect(voice.spoken.first,
        'السلام عليكم ورحمة الله وبركاته، أنا مساعدك، جاهز');
    expect(voice.spoken, contains('وجدت الشخص فاطمة حسن'));
    expect(calls, ['0133']);
  });

  test('ابحث عن واتصل بـ', () async {
    await c.handleCommand('ابحث عن فاطمة');
    expect(calls, isEmpty); // لا اتصال قبل التأكيد
    expect(voice.spoken.last, contains('أتصل بـ فاطمة حسن؟'));
    await c.handleCommand('نعم');
    await c.handleCommand('اتصل بـ فاطمة حسن');
    await c.handleCommand('تمام');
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
    await c.handleCommand('اتصل');
    expect(calls, ['0122']);
  });

  test('عدة نتائج ثم اختيار بالاسم', () async {
    await c.handleCommand('أحمد');
    await c.handleCommand('أحمد علي');
    await c.handleCommand('أيوه');
    expect(calls, ['0111']);
  });

  test('ابحث عن بدون اسم يسأل ثم يقبل الاسم', () async {
    await c.handleCommand('ابحث عن');
    expect(voice.spoken.last, 'ابحث عن مين؟');
    await c.handleCommand('فاطمة');
    await c.handleCommand('كلم');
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
    await c.handleCommand('أيوه');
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

  test('رفض التأكيد لا يتصل', () async {
    await c.handleCommand('فاطمة');
    await c.handleCommand('لا');
    expect(calls, isEmpty);
    expect(voice.spoken.last, contains('لغيت'));
    await c.handleCommand('فاطمة');
    await c.handleCommand('كلام مش مفهوم خالص');
    expect(voice.spoken.last, contains('قل أيوه'));
    await c.handleCommand('الغي');
    expect(calls, isEmpty);
  });

  test('خطان: يخيّره ثم يتصل فوراً بالخط المختار', () async {
    fakePhone.lines = const [
      CallLine(id: 'sim1', label: 'فودافون'),
      CallLine(id: 'sim2', label: 'أورانج'),
    ];
    await c.handleCommand('فاطمة');
    await c.handleCommand('أيوه');
    expect(calls, isEmpty);
    expect(voice.spoken.last, contains('الخط الأول فودافون'));
    expect(voice.spoken.last, contains('الخط الثاني أورانج'));
    await c.handleCommand('الثاني');
    expect(calls, ['0133']);
    expect(fakePhone.lineIds, ['sim2']);
  });

  test('اختيار الخط بالرقم العربي وباسم الشركة والإلغاء', () async {
    fakePhone.lines = const [
      CallLine(id: 'sim1', label: 'فودافون'),
      CallLine(id: 'sim2', label: 'أورانج'),
    ];
    await c.handleCommand('فاطمة');
    await c.handleCommand('أيوه');
    await c.handleCommand('الغي');
    expect(calls, isEmpty);
    await c.handleCommand('فاطمة');
    await c.handleCommand('أيوه');
    await c.handleCommand('١');
    expect(fakePhone.lineIds, ['sim1']);
  });

  test('بلا إذن مكالمات يقول صراحة ولا يتصل', () async {
    fakePermissions.phone = PermissionStatus.denied;
    await c.handleCommand('فاطمة');
    await c.handleCommand('أيوه');
    expect(calls, isEmpty);
    expect(voice.spoken.last, contains('إذن إجراء المكالمات'));
  });

  test('انهاء المكالمة ينهي ويرجع للرئيسية', () async {
    var home = 0;
    c.onReturnHomeRequest = () => home++;
    await c.handleCommand('انهاء المكالمة');
    expect(voice.spoken.last, contains('مفيش مكالمة'));
    fakePhone.inCall = true;
    await c.handleCommand('انهي المكالمة');
    expect(fakePhone.ends, 1);
    expect(home, 1);
    expect(voice.spoken.last, 'انتهت المكالمة، أنا جاهز');
  });

  test('انتهاء مكالمة بدأناها يرجع بمبصر ويستأنف الاستماع', () async {
    fakePhone.inCall = true;
    voice.queue.addAll(['فاطمة', 'أيوه']);
    voice.onEmpty = () => c.voiceLoopRunning = false;
    final loop = c.startVoiceLoop();
    await Future<void>.delayed(const Duration(milliseconds: 30));
    expect(calls, ['0133']);
    fakePhone.inCall = false; // الطرف الآخر أقفل
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await loop;
    expect(fakePhone.fronts, 1);
    expect(voice.spoken, contains('انتهت المكالمة، أنا جاهز'));
  });
}
