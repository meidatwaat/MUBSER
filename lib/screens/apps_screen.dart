import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import '../services/phone_service.dart';

/// شاشة التطبيقات والإنترنت: فتح أي تطبيق بالصوت أو باللمس،
/// وبحث صوتي في الإنترنت.
class AppsScreen extends StatefulWidget {
  final AppController controller;
  const AppsScreen({super.key, required this.controller});

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  AppController get c => widget.controller;
  List<Map<String, String>> _apps = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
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

  Future<void> _load() async {
    _apps = await PhoneService.installedApps();
    setState(() => _loading = false);
  }

  Future<void> _voiceOpen() async {
    await c.speak(c.s.sayAppName);
    final heard = await c.listenOncePublic();
    if (heard != null && heard.trim().isNotEmpty) {
      await c.handleCommand('افتح $heard');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = c.s;
    // اختصارات سريعة: كل تطبيق مرة واحدة (بالاسم العربي)
    const quick = [
      'يوتيوب',
      'واتساب',
      'فيسبوك',
      'خرائط',
      'جوجل',
      'كاميرا',
      'كروم',
      'تيك توك',
      'انستجرام',
    ];
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B3D66),
        title: Text(
          s.appsTitle,
          style: const TextStyle(fontSize: 26, color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _voiceOpen,
                icon: const Icon(Icons.mic, size: 30),
                label: Text(s.tapToTalk, style: const TextStyle(fontSize: 22)),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF0B3D66),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 18),
                ),
              ),
            ),
          ),
          if (c.status.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                c.status,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 20, color: Colors.black87),
              ),
            ),
          const SizedBox(height: 8),
          // اختصارات سريعة للتطبيقات المعروفة
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: quick
                  .map(
                    (name) => ActionChip(
                      label: Text(name, style: const TextStyle(fontSize: 19)),
                      onPressed: () => c.handleCommand('افتح $name'),
                    ),
                  )
                  .toList(),
            ),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : _apps.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            s.appNotFound,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _apps.length,
                        itemBuilder: (_, i) {
                          final app = _apps[i];
                          return ListTile(
                            leading: const CircleAvatar(
                              backgroundColor: Color(0xFF0B3D66),
                              child: Icon(Icons.apps, color: Colors.white),
                            ),
                            title: Text(
                              app['label'] ?? '',
                              style: const TextStyle(fontSize: 21),
                            ),
                            trailing: const Icon(Icons.open_in_new),
                            onTap: () async {
                              await c.speak(
                                '${c.s.openingApp}${app['label']}',
                              );
                              await PhoneService.launchAppByPackage(
                                app['package'] ?? '',
                              );
                            },
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
