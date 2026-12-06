import 'package:flutter/material.dart';

import '../services/app_controller.dart';
import '../services/contacts_service.dart';
import '../services/phone_service.dart';

/// شاشة جهات الاتصال: بحث صوتي + قائمة كبيرة.
/// قل الاسم -> يقرأ النتائج -> قل الرقم أو الاسم -> يتصل.
class ContactsScreen extends StatefulWidget {
  final AppController controller;
  const ContactsScreen({super.key, required this.controller});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  AppController get c => widget.controller;
  final _search = TextEditingController();
  List<VoiceContact> _shown = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
    c.addListener(_onChange);
  }

  @override
  void dispose() {
    _search.dispose();
    c.removeListener(_onChange);
    super.dispose();
  }

  void _onChange() {
    if (mounted) setState(() {});
  }

  Future<void> _load() async {
    await c.contacts.load();
    setState(() {
      _shown = c.contacts.all;
      _loading = false;
    });
  }

  void _filter(String q) {
    setState(() {
      _shown = q.trim().isEmpty
          ? c.contacts.all
          : c.contacts.findByName(q, maxResults: 50);
    });
  }

  Future<void> _voiceSearch() async {
    await c.speak(c.s.sayContactName);
    final heard = await c.listenOncePublic();
    if (heard != null && heard.trim().isNotEmpty) {
      await c.callContactByName(heard);
    }
  }

  Future<void> _call(VoiceContact contact) async {
    await c.speak('${c.s.calling}${contact.name}');
    await PhoneService.makeCall(contact.phone);
  }

  @override
  Widget build(BuildContext context) {
    final s = c.s;
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF0B3D66),
        title: Text(
          s.contactsTitle,
          style: const TextStyle(fontSize: 26, color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _search,
                    onChanged: _filter,
                    style: const TextStyle(fontSize: 22),
                    decoration: InputDecoration(
                      hintText: s.sayContactName,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Semantics(
                  button: true,
                  label: s.tapToTalk,
                  child: InkWell(
                    onTap: _voiceSearch,
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: const Color(0xFF0B3D66),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(Icons.mic, color: Colors.white, size: 34),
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
                : _shown.isEmpty
                    ? Center(
                        child: Text(
                          s.noContactFound,
                          style: const TextStyle(fontSize: 22),
                        ),
                      )
                    : ListView.builder(
                        itemCount: _shown.length,
                        itemBuilder: (_, i) {
                          final contact = _shown[i];
                          return Semantics(
                            button: true,
                            label: '${contact.name}, ${contact.phone}',
                            child: ListTile(
                              leading: const CircleAvatar(
                                backgroundColor: Color(0xFF0B3D66),
                                child: Icon(Icons.person, color: Colors.white),
                              ),
                              title: Text(
                                contact.name,
                                style: const TextStyle(fontSize: 22),
                              ),
                              subtitle: Text(
                                contact.phone,
                                style: const TextStyle(fontSize: 18),
                                textDirection: TextDirection.ltr,
                              ),
                              trailing: const Icon(
                                Icons.call,
                                color: Color(0xFF0B3D66),
                                size: 30,
                              ),
                              onTap: () => _call(contact),
                            ),
                          );
                        },
                      ),
          ),
        ],
      ),
    );
  }
}
