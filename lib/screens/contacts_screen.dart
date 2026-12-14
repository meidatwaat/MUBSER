import 'package:flutter/material.dart';

import '../services/app_controller.dart';

/// قائمة الاتصال ضمن مسار البحث والاتصال نفسه: لمس اسم يتصل به.
/// الاستماع الصوتي في الشاشة الرئيسية يستمر أثناء فتح القائمة.
class ContactsScreen extends StatefulWidget {
  final AppController controller;
  const ContactsScreen({super.key, required this.controller});

  @override
  State<ContactsScreen> createState() => _ContactsScreenState();
}

class _ContactsScreenState extends State<ContactsScreen> {
  AppController get c => widget.controller;

  @override
  void initState() {
    super.initState();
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

  @override
  Widget build(BuildContext context) {
    final s = c.s;
    final contacts = c.contacts.all;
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
      body: contacts.isEmpty
          ? Center(
              child: Text(s.noContacts, style: const TextStyle(fontSize: 22)),
            )
          : ListView.builder(
              itemCount: contacts.length,
              itemBuilder: (_, i) {
                final contact = contacts[i];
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
                    onTap: () => c.callContact(contact),
                  ),
                );
              },
            ),
    );
  }
}
