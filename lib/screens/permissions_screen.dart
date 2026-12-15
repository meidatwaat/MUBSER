import 'dart:async';

import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

import '../services/app_controller.dart';

/// شاشة «الإعدادات والأذونات»: حالة كل إذن مطلوب وزر واضح لطلبه،
/// أو لفتح إعدادات التطبيق في النظام عند الرفض النهائي.
/// تعيد الفحص عند الرجوع من إعدادات النظام.
class PermissionsScreen extends StatefulWidget {
  final AppController controller;
  const PermissionsScreen({super.key, required this.controller});

  @override
  State<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends State<PermissionsScreen>
    with WidgetsBindingObserver {
  AppController get c => widget.controller;

  PermissionStatus? _contacts;
  PermissionStatus? _microphone;
  PermissionStatus? _phone;
  bool? _canInstall;
  bool? _accessibility;
  bool _busy = false;

  /// آخر حالات قُرئت بصوت عالٍ: القراءة عند الفتح، ثم من جديد فقط
  /// إن تغيرت حالة بعد الرجوع من إعدادات النظام أو منح إذن.
  String? _lastReadout;
  bool _refreshing = false;
  bool _refreshAgain = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refresh());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) unawaited(_refresh());
  }

  Future<void> _refresh() async {
    if (_refreshing) {
      _refreshAgain = true;
      return;
    }
    _refreshing = true;
    try {
      await _refreshOnce();
    } finally {
      _refreshing = false;
    }
    if (_refreshAgain) {
      _refreshAgain = false;
      await _refresh();
    }
  }

  Future<void> _refreshOnce() async {
    try {
      final contacts = await c.permissions.contactsStatus();
      final microphone = await c.permissions.microphoneStatus();
      final phone = await c.permissions.phoneStatus();
      final canInstall = await c.updateService.canInstallPackages();
      final accessibility = await c.permissions.accessibilityEnabled();
      if (!mounted) return;
      setState(() {
        _contacts = contacts;
        _microphone = microphone;
        _phone = phone;
        _canInstall = canInstall;
        _accessibility = accessibility;
      });
      // قراءة العناوين وحالاتها بصوت عالٍ بالفصحى المشكّلة: عند الفتح،
      // ومن جديد كاملة إن تغيرت حالة. حلقة الاستماع موقوفة ما دامت
      // هذه الشاشة مفتوحة، وتستأنف عند الرجوع كما كانت.
      final readout = c.s.settingsReadout(
        contacts: contacts.isGranted,
        microphone: microphone.isGranted,
        phone: phone.isGranted,
        install: canInstall,
        volumeLaunch: accessibility,
      );
      if (readout != _lastReadout) {
        _lastReadout = readout;
        await c.speak(readout);
      }
      if (contacts.isGranted) await c.refreshContacts();
    } catch (_) {
      // تعذر الفحص لا يوقع الشاشة؛ تبقى الأزرار متاحة للمحاولة.
      if (mounted) setState(() {});
    }
  }

  Future<void> _act(Future<void> Function() action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action();
    } catch (_) {
    } finally {
      if (mounted) setState(() => _busy = false);
    }
    await _refresh();
  }

  Widget _row({
    required IconData icon,
    required String title,
    required String why,
    required bool granted,
    required String buttonLabel,
    required Future<void> Function() onPressed,
  }) {
    final s = c.s;
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(icon, size: 36, color: const Color(0xFF0B3D66)),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Icon(
                  granted ? Icons.check_circle : Icons.cancel,
                  size: 32,
                  color: granted ? Colors.green : const Color(0xFFB3261E),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(why, style: const TextStyle(fontSize: 18)),
            const SizedBox(height: 4),
            Text(
              granted ? s.permissionGranted : s.permissionMissing,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: granted ? Colors.green : const Color(0xFFB3261E),
              ),
            ),
            if (!granted) ...[
              const SizedBox(height: 14),
              ElevatedButton(
                onPressed: _busy ? null : () => unawaited(_act(onPressed)),
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size.fromHeight(60),
                  backgroundColor: const Color(0xFF0B3D66),
                  foregroundColor: Colors.white,
                ),
                child: Text(
                  buttonLabel,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// رفض نهائي: النافذة لن تظهر مجدداً، فالزر يفتح إعدادات النظام.
  String _labelFor(PermissionStatus? status) =>
      status != null && status.isPermanentlyDenied
          ? c.s.openAppSettingsLabel
          : c.s.allowNow;

  Future<void> _requestOrSettings(
    PermissionStatus? status,
    Future<PermissionStatus> Function() request,
  ) async {
    if (status != null && status.isPermanentlyDenied) {
      await c.permissions.openSettings();
    } else {
      await request();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = c.s;
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B3D66),
        foregroundColor: Colors.white,
        title: Text(
          s.settingsAndPermissions,
          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            _row(
              icon: Icons.contacts,
              title: s.contactsPermission,
              why: s.contactsPermissionWhy,
              granted: _contacts?.isGranted ?? false,
              buttonLabel: _labelFor(_contacts),
              onPressed: () => _requestOrSettings(
                _contacts,
                c.permissions.requestContacts,
              ),
            ),
            _row(
              icon: Icons.mic,
              title: s.microphonePermission,
              why: s.microphonePermissionWhy,
              granted: _microphone?.isGranted ?? false,
              buttonLabel: _labelFor(_microphone),
              onPressed: () => _requestOrSettings(
                _microphone,
                c.permissions.requestMicrophone,
              ),
            ),
            _row(
              icon: Icons.call,
              title: s.phonePermission,
              why: s.phonePermissionWhy,
              granted: _phone?.isGranted ?? false,
              buttonLabel: _labelFor(_phone),
              onPressed: () => _requestOrSettings(
                _phone,
                c.permissions.requestPhone,
              ),
            ),
            _row(
              icon: Icons.system_update,
              title: s.installPermission,
              why: s.installPermissionWhy,
              granted: _canInstall ?? false,
              buttonLabel: s.openAppSettingsLabel,
              onPressed: c.updateService.openInstallSettings,
            ),
            _row(
              icon: Icons.volume_up,
              title: s.volumeShortcut,
              why: s.volumeShortcutWhy,
              granted: _accessibility ?? false,
              buttonLabel: s.openAccessibilitySettings,
              onPressed: c.permissions.openAccessibilitySettings,
            ),
          ],
        ),
      ),
    );
  }
}
