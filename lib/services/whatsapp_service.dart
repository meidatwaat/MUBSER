import 'dart:io';

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// رسالة واتساب واردة تم التقاطها من الإشعارات (أندرويد فقط).
class WhatsappMessage {
  final String sender;
  final String text;
  final DateTime time;

  const WhatsappMessage({
    required this.sender,
    required this.text,
    required this.time,
  });

  factory WhatsappMessage.fromMap(Map m) {
    return WhatsappMessage(
      sender: (m['sender'] ?? '').toString(),
      text: (m['text'] ?? '').toString(),
      time: DateTime.fromMillisecondsSinceEpoch(
        (m['time'] as num?)?.toInt() ?? DateTime.now().millisecondsSinceEpoch,
      ),
    );
  }
}

/// قراءة رسائل واتساب عبر مستمع الإشعارات (أندرويد).
/// ملاحظة: لا يمكن لأي تطبيق قراءة رسائل واتساب مباشرة؛ الطريقة المتاحة هي
/// قراءة الإشعارات الواردة بعد أن يفعّل المستخدم وصول الإشعارات لمُبصر.
class WhatsappService {
  static const _channel = MethodChannel('mubser/whatsapp');

  /// آخر رسائل واتساب الملتقطة من الإشعارات (الأحدث أولاً).
  static Future<List<WhatsappMessage>> recentMessages() async {
    if (!Platform.isAndroid) return [];
    try {
      final list =
          await _channel.invokeMethod<List>('getRecentMessages') ?? [];
      return list
          .whereType<Map>()
          .map(WhatsappMessage.fromMap)
          .where((m) => m.text.trim().isNotEmpty)
          .toList();
    } on MissingPluginException {
      return [];
    } on PlatformException {
      return [];
    }
  }

  /// فتح واتساب (أو محادثة رقم معين).
  static Future<bool> openWhatsApp({String? phone}) async {
    final url = phone == null || phone.isEmpty
        ? 'https://wa.me/'
        : 'https://wa.me/$phone';
    try {
      final uri = Uri.parse(url);
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
    return false;
  }
}
