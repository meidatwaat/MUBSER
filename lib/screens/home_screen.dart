import 'dart:async';

import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import 'contacts_screen.dart';

/// الشاشة الرئيسية: خيار الميزة الوحيد هو زر ضخم للبحث في جهات الاتصال
/// والاتصال، وتحته زر ثانوي واضح لتحديث البرنامج. يبدأ الاستماع تلقائياً
/// بعد تحية الفتح، واللمس يوقف/يعيد.
class HomeScreen extends StatefulWidget {
  final AppController controller;
  const HomeScreen({super.key, required this.controller});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppController get c => widget.controller;
  bool _contactsOpen = false;

  @override
  void initState() {
    super.initState();
    c.addListener(_onChange);
    c.onOpenContactsRequest = _openContacts;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(c.startVoiceLoop());
    });
  }

  @override
  void dispose() {
    c.onOpenContactsRequest = null;
    c.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  Future<void> _toggleLoop() async {
    if (c.updateRunning) return;
    if (c.voiceLoopRunning) {
      await c.stopVoiceLoop();
    } else {
      unawaited(c.startVoiceLoop());
    }
  }

  void _openContacts() {
    if (!mounted || _contactsOpen) return;
    _contactsOpen = true;
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => ContactsScreen(controller: c)),
    ).whenComplete(() => _contactsOpen = false);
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
            Expanded(
              flex: 3,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: Semantics(
                  button: true,
                  label: s.tapToTalk,
                  child: GestureDetector(
                    onTap: _toggleLoop,
                    child: Container(
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: c.voiceLoopRunning
                            ? const Color(0xFFB3261E)
                            : const Color(0xFF0B3D66),
                        borderRadius: BorderRadius.circular(28),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            c.voiceLoopRunning ? Icons.stop : Icons.mic,
                            size: 96,
                            color: Colors.white,
                          ),
                          const SizedBox(height: 12),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16),
                            child: Text(
                              c.voiceLoopRunning
                                  ? (c.isListening ? s.listening : s.speaking)
                                  : s.tapToTalk,
                              textAlign: TextAlign.center,
                              style: const TextStyle(
                                fontSize: 26,
                                fontWeight: FontWeight.bold,
                                color: Colors.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (c.updateProgress != null) ...[
                    LinearProgressIndicator(
                      value: c.updateProgress,
                      minHeight: 8,
                    ),
                    const SizedBox(height: 10),
                  ],
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: c.updateRunning
                          ? null
                          : () => unawaited(c.checkForUpdateManually()),
                      icon: c.updateRunning
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(strokeWidth: 3),
                            )
                          : const Icon(Icons.system_update, size: 28),
                      label: Text(
                        c.updateProgress == null
                            ? s.updateProgram
                            : '${s.updateProgram} ${(c.updateProgress! * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(68),
                        backgroundColor: const Color(0xFF0B3D66),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(18),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
