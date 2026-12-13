import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import 'apps_screen.dart';
import 'contacts_screen.dart';
import 'settings_screen.dart';
import 'whatsapp_screen.dart';

/// الشاشة الرئيسية: زر تحدث ضخم يملأ الشاشة + أزرار كبيرة للوصول السريع.
/// كل شيء يعمل بالصوت، والأزرار كبيرة لضعاف البصر.
class HomeScreen extends StatefulWidget {
  final AppController controller;
  const HomeScreen({super.key, required this.controller});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppController get c => widget.controller;
  bool _loopStarted = false;

  @override
  void initState() {
    super.initState();
    c.addListener(_onChange);
    // أوامر صوتية تفتح صفحة (مثلاً "افتح قائمة الاتصال").
    c.onNavigateRequest = (route) {
      if (!mounted) return;
      switch (route) {
        case 'contacts':
          _open(ContactsScreen(controller: c));
        case 'whatsapp':
          _open(WhatsappScreen(controller: c));
        case 'settings':
          _open(SettingsScreen(controller: c));
      }
    };
  }

  @override
  void dispose() {
    c.onNavigateRequest = null;
    c.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleLoop() async {
    if (_loopStarted) {
      await c.stopVoiceLoop();
      setState(() => _loopStarted = false);
    } else {
      setState(() => _loopStarted = true);
      await c.startVoiceLoop();
      if (mounted) setState(() => _loopStarted = false);
    }
  }

  void _open(Widget page) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => page),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = c.s;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B3D66),
        centerTitle: true,
        title: Text(
          s.appName,
          style: const TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.bold,
            color: Colors.white,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            // نص الحالة: ما يقوله مُبصر الآن (كبير وواضح)
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: SingleChildScrollView(
                  child: Column(
                    children: [
                      Text(
                        c.status.isEmpty ? s.appSubtitle : c.status,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w600,
                          color: Colors.black87,
                        ),
                      ),
                      if (c.heardText.isNotEmpty) ...[
                        const SizedBox(height: 16),
                        Text(
                          '${s.iHeard}${c.heardText}',
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 20,
                            color: Colors.black54,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
            // زر التحدث الضخم — المس في أي مكان للتحدث
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Semantics(
                  button: true,
                  label: s.tapToTalk,
                  child: GestureDetector(
                    onTap: _toggleLoop,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: _loopStarted
                            ? const Color(0xFFB3261E)
                            : const Color(0xFF0B3D66),
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            _loopStarted ? Icons.stop : Icons.mic,
                            size: 96,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            _loopStarted
                                ? (c.isListening
                                    ? s.listening
                                    : s.speaking)
                                : s.tapToTalk,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 20),
            // أزرار الوصول السريع
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  _bigButton(
                    icon: Icons.call,
                    label: s.call,
                    onTap: () => _open(ContactsScreen(controller: c)),
                  ),
                  _bigButton(
                    icon: Icons.chat,
                    label: s.whatsappTitle,
                    onTap: () => _open(WhatsappScreen(controller: c)),
                  ),
                  _bigButton(
                    icon: Icons.apps,
                    label: s.apps,
                    onTap: () => _open(AppsScreen(controller: c)),
                  ),
                  _bigButton(
                    icon: Icons.settings,
                    label: s.settings,
                    onTap: () => _open(SettingsScreen(controller: c)),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }

  Widget _bigButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Semantics(
          button: true,
          label: label,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18),
            child: Container(
              height: 92,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF2F8),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: const Color(0xFFB9D2E8), width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 34, color: const Color(0xFF0B3D66)),
                  const SizedBox(height: 6),
                  Text(
                    label,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Color(0xFF0B3D66),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
