import 'dart:async';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import 'screens/home_screen.dart';
import 'services/app_controller.dart';
import 'services/contacts_service.dart';
import 'services/settings_service.dart';
import 'services/voice_service.dart';

/// مُبصر (MUBSER) — مساعد صوتي للمكفوفين.
/// الفتح: اضغط زر تعلية الصوت 3 مرات بسرعة (أندرويد — خدمة إمكانية الوصول)،
/// أو افتح التطبيق مباشرة، أو قل "يا سيري افتح مُبصر" على آيفون.
void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final settings = SettingsService();
  await settings.load();

  final voice = VoiceService(settings);
  final contacts = ContactsService();
  final controller = AppController(
    settings: settings,
    voice: voice,
    contacts: contacts,
  );

  runApp(MubserApp(controller: controller));
}

class MubserApp extends StatefulWidget {
  final AppController controller;
  const MubserApp({super.key, required this.controller});

  @override
  State<MubserApp> createState() => _MubserAppState();
}

class _MubserAppState extends State<MubserApp> with WidgetsBindingObserver {
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// عند الرجوع للتطبيق (مثلاً بعد تفعيل "التثبيت من مصادر غير معروفة"
  /// في الإعدادات): أعد فحص التحديث فوراً، فيبدأ التنزيل مباشرة دون
  /// انتظار إعادة فتح التطبيق أو أمر صوتي.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(widget.controller.checkForUpdateOnLaunch());
    }
  }

  Future<void> _init() async {
    // أذونات أساسية: الميكروفون (للأوامر الصوتية) وجهات الاتصال (للاتصال)
    try {
      await [
        Permission.microphone,
        Permission.contacts,
        Permission.notification,
      ].request();
    } catch (_) {
      // جهاز بلا مدير أذونات (مثلاً اختبار) — يكمل التطبيق بدونه
    }
    await widget.controller.init();
    // فحص التحديث الذاتي عند الفتح — دون انتظار، حتى لا يؤخر ظهور التطبيق.
    // صامت إن لم يوجد تحديث أو تعذر الفحص.
    unawaited(widget.controller.checkForUpdateOnLaunch());
    if (mounted) setState(() => _ready = true);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'مُبصر MUBSER',
      debugShowCheckedModeBanner: false,
      // اتجاه الواجهة حسب اللغة: عربي RTL، باقي اللغات LTR
      locale: Locale(widget.controller.settings.languageCode),
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF0B3D66)),
      ),
      home: _ready
          ? HomeScreen(controller: widget.controller)
          : const Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.visibility, size: 80, color: Color(0xFF0B3D66)),
                    SizedBox(height: 16),
                    Text(
                      'مُبصر',
                      style: TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF0B3D66),
                      ),
                    ),
                    SizedBox(height: 24),
                    CircularProgressIndicator(),
                  ],
                ),
              ),
            ),
    );
  }
}
