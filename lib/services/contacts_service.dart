import 'package:flutter/foundation.dart';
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

  @visibleForTesting
  void seedForTest(List<VoiceContact> contacts) {
    _contacts = [...contacts]..sort((a, b) => a.name.compareTo(b.name));
    _loaded = true;
  }

  Future<bool> requestPermission() async {
    final status = await Permission.contacts.request();
    return status.isGranted;
  }

  /// [request] false عند الرجوع للتطبيق: نعيد التحميل إن كان الإذن
  /// ممنوحاً، من غير نافذة إذن مفاجئة.
  Future<bool> load({bool request = true}) async {
    try {
      if (!request && !(await Permission.contacts.status).isGranted) {
        _loaded = false;
        return false;
      }
      // readonly ضرورية: الافتراضي في flutter_contacts يطلب أيضاً
      // WRITE_CONTACTS، وهو غير معلن في المانيفست لأن التطبيق يقرأ فقط،
      // فكان الطلب يرجع false دائماً وتبدو جهات الاتصال غير متاحة.
      final granted = await FlutterContacts.requestPermission(readonly: true);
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

  /// بحث بالاسم في جهات الاتصال فقط.
  /// المطابقة الواضحة أولاً؛ والتقريبية محافظة (نفس الحرف الأول وكل
  /// كلمات البحث قريبة) حتى لا يتصل التطبيق بشخص غلط مثل محمد بدل أحمد.
  List<VoiceContact> findByName(String query, {int maxResults = 5}) {
    final q = normalizeArabic(query);
    if (q.isEmpty) return [];
    final exact = _contacts.where((c) => nameMatches(q, c.name)).toList();
    if (exact.isNotEmpty) return exact.take(maxResults).toList();

    bool closeWord(String a, String b) {
      if (a.isEmpty || b.isEmpty || a[0] != b[0]) return false;
      final limit = a.length <= 5 ? 1 : 2;
      return levenshtein(a, b) <= limit;
    }

    final qWords = q.split(' ').where((w) => w.isNotEmpty).toList();
    final fuzzy = _contacts.where((c) {
      final words = normalizeArabic(c.name).split(' ');
      return qWords.every((qw) => words.any((w) => closeWord(qw, w)));
    }).toList();
    return fuzzy.take(maxResults).toList();
  }
}
