import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import '../services/phone_service.dart';
import '../services/settings_service.dart';

/// شاشة الإعدادات: اللغة، سرعة الكلام ونبرته ومستواه،
/// وحالة الفتح بثلاث ضغطات وقراءة إشعارات واتساب — كلها تعمل باللمس وبالصوت.
class SettingsScreen extends StatefulWidget {
  final AppController controller;
  const SettingsScreen({super.key, required this.controller});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  AppController get c => widget.controller;
  bool _accessEnabled = false;
  bool _notifEnabled = false;
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _check();
    c.addListener(_onChange);
  }

  @override
  void dispose() {
    c.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  Future<void> _check() async {
    _accessEnabled = await PhoneService.isAccessibilityEnabled();
    _notifEnabled = await PhoneService.isNotificationAccessEnabled();
    setState(() => _checking = false);
  }

  Future<void> _setLanguage(String code) async {
    await c.settings.setLanguage(code);
    await c.voice.applyLanguage();
    setState(() {});
    await c.speak(c.s.languageChanged);
  }

  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final settings = c.settings;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B3D66),
        title: Text(
          s.settingsTitle,
          style: const TextStyle(fontSize: 26, color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          // اللغة
          Text(
            s.chooseLanguage,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: supportedLanguages.map((lang) {
              final selected = settings.languageCode == lang.code;
              return ChoiceChip(
                label: Text(
                  '${lang.nameAr} (${lang.nameNative})',
                  style: const TextStyle(fontSize: 19),
                ),
                selected: selected,
                selectedColor: const Color(0xFF0B3D66),
                labelStyle: TextStyle(
                  color: selected ? Colors.white : Colors.black87,
                ),
                onSelected: (_) => _setLanguage(lang.code),
              );
            }).toList(),
          ),
          const SizedBox(height: 8),
          const Text(
            'قل: "غير اللغة للإنجليزية" — لتغييرها بالصوت',
            style: TextStyle(fontSize: 17, color: Colors.black54),
          ),
          const Divider(height: 40),

          // سرعة الكلام
          _sliderRow(
            label: s.speechRate,
            value: settings.speechRate,
            min: 0.3,
            max: 1.0,
            onChanged: (v) async {
              await settings.setSpeechRate(v);
              await c.voice.applyRate();
              setState(() {});
            },
          ),
          // نبرة الصوت
          _sliderRow(
            label: s.speechPitch,
            value: settings.speechPitch,
            min: 0.5,
            max: 2.0,
            onChanged: (v) async {
              await settings.setSpeechPitch(v);
              await c.voice.applyPitch();
              setState(() {});
            },
          ),
          // مستوى الصوت
          _sliderRow(
            label: s.speechVolume,
            value: settings.speechVolume,
            min: 0.0,
            max: 1.0,
            onChanged: (v) async {
              await settings.setSpeechVolume(v);
              await c.voice.applyVolume();
              setState(() {});
            },
          ),
          const Divider(height: 40),

          // الفتح بثلاث ضغطات
          _statusCard(
            title: s.triplePressTitle,
            enabled: _accessEnabled,
            onText: s.triplePressOn,
            offText: s.triplePressOff,
            onOpen: () => PhoneService.openAccessibilitySettings(),
            checking: _checking,
          ),
          const SizedBox(height: 16),

          // قراءة إشعارات واتساب
          _statusCard(
            title: s.notificationAccessTitle,
            enabled: _notifEnabled,
            onText: s.notificationAccessOn,
            offText: s.notificationAccessOff,
            onOpen: () => PhoneService.openNotificationSettings(),
            checking: _checking,
          ),
        ],
      ),
    );
  }

  Widget _sliderRow({
    required String label,
    required double value,
    required double min,
    required double max,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '$label: ${value.toStringAsFixed(2)}',
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w600),
          ),
          Slider(
            value: value,
            min: min,
            max: max,
            divisions: 14,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _statusCard({
    required String title,
    required bool enabled,
    required String onText,
    required String offText,
    required VoidCallback onOpen,
    required bool checking,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: enabled ? const Color(0xFFE8F5E9) : const Color(0xFFFFF3E0),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: enabled ? const Color(0xFF81C784) : const Color(0xFFFFB74D),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                enabled ? Icons.check_circle : Icons.warning,
                color: enabled ? Colors.green : Colors.orange,
                size: 30,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            checking ? '...' : (enabled ? onText : offText),
            style: const TextStyle(fontSize: 19),
          ),
          if (!enabled && !checking) ...[
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: onOpen,
              child: Text(c.s.openSettings, style: const TextStyle(fontSize: 19)),
            ),
          ],
        ],
      ),
    );
  }
}
