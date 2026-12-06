import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import '../services/phone_service.dart';
import '../services/whatsapp_service.dart';

/// شاشة واتساب: قراءة آخر الرسائل الواردة بصوت واضح، واحدة تلو الأخرى.
class WhatsappScreen extends StatefulWidget {
  final AppController controller;
  const WhatsappScreen({super.key, required this.controller});

  @override
  State<WhatsappScreen> createState() => _WhatsappScreenState();
}

class _WhatsappScreenState extends State<WhatsappScreen> {
  AppController get c => widget.controller;
  bool _loading = true;
  bool _accessEnabled = false;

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
    _accessEnabled = await PhoneService.isNotificationAccessEnabled();
    await c.readWhatsappAloud();
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final msgs = c.lastWhatsapp;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF075E54),
        title: Text(
          s.whatsappTitle,
          style: const TextStyle(fontSize: 26, color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          if (!_accessEnabled)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF3E0),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFFFB74D)),
              ),
              child: Column(
                children: [
                  Text(
                    s.notificationAccessOff,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 20),
                  ),
                  const SizedBox(height: 12),
                  ElevatedButton(
                    onPressed: () =>
                        PhoneService.openNotificationSettings(),
                    child: Text(s.openSettings, style: const TextStyle(fontSize: 20)),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => c.readWhatsappAloud(),
                    icon: const Icon(Icons.volume_up, size: 28),
                    label: Text(
                      s.readingWhatsapp,
                      style: const TextStyle(fontSize: 20),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF075E54),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => WhatsappService.openWhatsApp(),
                    icon: const Icon(Icons.open_in_new, size: 28),
                    label: Text(
                      s.openingWhatsapp,
                      style: const TextStyle(fontSize: 20),
                    ),
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                  ),
                ),
              ],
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
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : msgs.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            s.noWhatsappMessages,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 22),
                          ),
                        ),
                      )
                    : ListView.builder(
                        itemCount: msgs.length,
                        itemBuilder: (_, i) {
                          final m = msgs[i];
                          final isCurrent = i == c.whatsappIndex;
                          return Card(
                            color: isCurrent
                                ? const Color(0xFFE8F5E9)
                                : Colors.white,
                            margin: const EdgeInsets.symmetric(
                              horizontal: 16,
                              vertical: 6,
                            ),
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFF075E54),
                                child: Icon(Icons.chat, color: Colors.white),
                              ),
                              title: Text(
                                m.sender,
                                style: const TextStyle(
                                  fontSize: 21,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              subtitle: Text(
                                m.text,
                                style: const TextStyle(fontSize: 19),
                              ),
                              onTap: () => c.nextWhatsapp(),
                            ),
                          );
                        },
                      ),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: msgs.isEmpty ? null : () => c.nextWhatsapp(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF075E54),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: Text(
                  s.nextMessage,
                  style: const TextStyle(fontSize: 20),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
