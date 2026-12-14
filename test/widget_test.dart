import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:mubser/main.dart';
import 'package:mubser/services/app_controller.dart';
import 'package:mubser/services/contacts_service.dart';
import 'package:mubser/services/update_service.dart';
import 'package:mubser/services/voice_service.dart';

/// عميل HTTP وهمي يفشل فوراً: فحص التحديث عند الفتح يجب ألا يلمس الشبكة
/// الحقيقية في الاختبارات.
class _FailingHttpClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) {
    throw http.ClientException('no network in tests');
  }
}

/// في بيئة الاختبار لا توجد منصة حقيقية، واستدعاء قناة منصة بلا معالج
/// وهمي لا يعود أبداً (fake async) — لذلك نركّب معالجات وهمية للقنوات
/// التي يستخدمها التطبيق أثناء التهيئة.
void _installChannelMocks() {
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  // الأذونات: رفض الكل
  messenger.setMockMethodCallHandler(
    const MethodChannel('flutter.baseflow.com/permissions/methods'),
    (call) async => <int, int>{},
  );
  // النطق: لا شيء
  messenger.setMockMethodCallHandler(
    const MethodChannel('flutter_tts'),
    (call) async => null,
  );
  // التعرف على الكلام: غير متاح
  messenger.setMockMethodCallHandler(
    const MethodChannel('plugin.csdcorp.com/speech_to_text'),
    (call) async {
      if (call.method == 'initialize') return false;
      return null;
    },
  );
  // جهات الاتصال: الإذن مرفوض
  messenger.setMockMethodCallHandler(
    const MethodChannel('github.com/QuisApp/flutter_contacts'),
    (call) async {
      if (call.method == 'requestPermission') return false;
      return null;
    },
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('MUBSER يفتح ويعرض شاشة التحميل ثم الرئيسية', (
    WidgetTester tester,
  ) async {
    _installChannelMocks();
    final controller = AppController(
      voice: VoiceService(),
      contacts: ContactsService(),
      updateService: UpdateService(httpClient: _FailingHttpClient()),
    );

    await tester.pumpWidget(MubserApp(controller: controller));
    // شاشة التحميل تحمل اسم التطبيق
    expect(find.text('مُبصر'), findsOneWidget);

    // بعد اكتمال التهيئة تظهر الشاشة الرئيسية بزر التحدث
    // (بدون pumpAndSettle لأن مؤشر التحميل متحرك باستمرار)
    for (var i = 0; i < 30; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('مُبصر'), findsWidgets);
    expect(find.byIcon(Icons.mic), findsOneWidget);
    // ميزة واحدة، مع أيقونة إعدادات للأذونات وبلا زر تحديث ما لا توجد نسخة.
    expect(find.byIcon(Icons.chat), findsNothing);
    expect(find.byIcon(Icons.apps), findsNothing);
    expect(find.byIcon(Icons.settings), findsOneWidget);
    expect(find.byIcon(Icons.system_update), findsNothing);
    expect(find.text('ابحث في جهات الاتصال واتصل'), findsOneWidget);
  });
}
