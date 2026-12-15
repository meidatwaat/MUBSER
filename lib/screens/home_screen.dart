import 'dart:async';

import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import 'contacts_screen.dart';
import 'permissions_screen.dart';

/// الشاشة الرئيسية: خيار الميزة الوحيد هو زر ضخم للبحث في جهات الاتصال
/// والاتصال، وأيقونة ترس للإعدادات والأذونات. زر التحديث لا يظهر إلا
/// إن أُكّدت نسخة أحدث منشورة. يبدأ الاستماع بعد تحية الفتح.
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
    c.onOpenSettingsRequest = () => unawaited(_openPermissions());
    c.onReturnHomeRequest = () {
      if (mounted) Navigator.of(context).popUntil((r) => r.isFirst);
    };
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) unawaited(c.startVoiceLoop());
    });
  }

  @override
  void dispose() {
    c.onOpenContactsRequest = null;
    c.onOpenSettingsRequest = null;
    c.onReturnHomeRequest = null;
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

  Future<void> _openPermissions() async {
    if (c.updateRunning) return;
    await c.pauseVoiceLoop();
    if (!mounted) return;
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => PermissionsScreen(controller: c)),
    );
    await c.refreshContacts();
    c.resumeVoiceLoopIfDesired();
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
        actions: [
          Semantics(
            button: true,
            label: s.settingsAndPermissions,
            child: IconButton(
              tooltip: s.settingsAndPermissions,
              icon: const Icon(Icons.settings, size: 36, color: Colors.white),
              onPressed: () => unawaited(_openPermissions()),
            ),
          ),
        ],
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
            if (c.pendingLineChoices.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var i = 0; i < c.pendingLineChoices.length; i++) ...[
                      if (i > 0) const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          // لمس الرقم يبدأ الاتصال فوراً بذلك الخط.
                          onPressed: () => unawaited(c.chooseLineByTap(i)),
                          icon: const Icon(Icons.call, size: 32),
                          label: Text(
                            c.pendingLineChoices[i].label.trim().isEmpty
                                ? 'الخط ${'١٢٣٤٥٦٧٨٩'[i]}'
                                : '${'١٢٣٤٥٦٧٨٩'[i]}  ${c.pendingLineChoices[i].label.trim()}',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            minimumSize: const Size.fromHeight(84),
                            backgroundColor: const Color(0xFF0B6E4F),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(18),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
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
            if (c.availableUpdate != null)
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
                            : () => unawaited(c.installAvailableUpdate()),
                        icon: c.updateRunning
                            ? const SizedBox(
                                width: 22,
                                height: 22,
                                child:
                                    CircularProgressIndicator(strokeWidth: 3),
                              )
                            : const Icon(Icons.system_update, size: 28),
                        label: Text(
                          c.updateProgress == null
                              ? '${s.updateProgram} ${_versionOf(c.availableUpdate!.tag)}'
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

/// v1.0.8+9 ← 1.0.8 لعرضها على زر التحديث.
String _versionOf(String tag) {
  var v = tag.trim();
  if (v.startsWith('v') || v.startsWith('V')) v = v.substring(1);
  return v.split('+').first;
}
