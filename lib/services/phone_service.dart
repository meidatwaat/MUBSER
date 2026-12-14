import 'package:url_launcher/url_launcher.dart';

/// الاتصال الهاتفي فقط — الخيار الوحيد في هذه النسخة.
class PhoneService {
  /// إجراء مكالمة هاتفية (يفتح شاشة الاتصال — أندرويد و iOS).
  static Future<bool> makeCall(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri);
      }
    } catch (_) {}
    return false;
  }
}
