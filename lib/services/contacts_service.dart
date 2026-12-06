import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';

import 'text_utils.dart';

/// جهة اتصال مبسطة للاستخدام الصوتي.
class VoiceContact {
  final String name;
  final String phone;
  const VoiceContact({required this.name, required this.phone});
}

/// قراءة جهات الاتصال والبحث فيها بالاسم (مع تطبيع العربية).
class ContactsService {
  List<VoiceContact> _contacts = [];
  bool _loaded = false;

  List<VoiceContact> get all => List.unmodifiable(_contacts);
  bool get isLoaded => _loaded;

  Future<bool> requestPermission() async {
    final status = await Permission.contacts.request();
    return status.isGranted;
  }

  Future<bool> load() async {
    try {
      final granted = await FlutterContacts.requestPermission();
      if (!granted) return false;
      final list = await FlutterContacts.getContacts(
        withProperties: true,
        withPhoto: false,
      );
      _contacts = [];
      for (final c in list) {
        final name = c.displayName.trim();
        if (name.isEmpty) continue;
        if (c.phones.isEmpty) continue;
        final phone = c.phones.first.number.replaceAll(RegExp(r'[\s-]'), '');
        if (phone.isEmpty) continue;
        _contacts.add(VoiceContact(name: name, phone: phone));
      }
      // ترتيب أبجدي
      _contacts.sort((a, b) => a.name.compareTo(b.name));
      _loaded = true;
      return true;
    } catch (_) {
      return false;
    }
  }

  /// بحث تقريبي بالاسم: مطابقة بالاحتواء أولاً، ثم الأقرب حسب ليفنشتاين.
  List<VoiceContact> findByName(String query, {int maxResults = 5}) {
    final q = normalizeArabic(query);
    if (q.isEmpty) return [];
    final exact = <VoiceContact>[];
    final fuzzy = <({VoiceContact c, int d})>[];
    for (final c in _contacts) {
      final n = normalizeArabic(c.name);
      if (n.contains(q) || q.contains(n)) {
        exact.add(c);
      } else {
        // قارن كلمة بكلمة: أقرب كلمة في الاسم لكلمة البحث
        var best = 99;
        for (final w in n.split(' ')) {
          for (final qw in q.split(' ')) {
            final d = levenshtein(qw, w);
            if (d < best) best = d;
          }
        }
        if (best <= 2) fuzzy.add((c: c, d: best));
      }
    }
    fuzzy.sort((a, b) => a.d.compareTo(b.d));
    final result = [...exact, ...fuzzy.map((e) => e.c)];
    return result.take(maxResults).toList();
  }
}
