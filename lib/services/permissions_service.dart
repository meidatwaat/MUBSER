import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

/// أذونات النظام التي تحتاجها نسخة جهات الاتصال.
/// غلاف صغير قابل للاستبدال في الاختبارات.
class PermissionsService {
  static const _phone = MethodChannel('mubser/phone');

  Future<PermissionStatus> contactsStatus() => Permission.contacts.status;

  Future<PermissionStatus> microphoneStatus() => Permission.microphone.status;

  Future<PermissionStatus> requestContacts() => Permission.contacts.request();

  Future<PermissionStatus> requestMicrophone() =>
      Permission.microphone.request();

  /// مجموعة الهاتف في أندرويد: إجراء المكالمات وحالة الهاتف
  /// (لمعرفة الشرائح) والرد على المكالمات (لإنهائها) — كلها معلنة
  /// في المانيفست وتُطلب معاً بهذا الإذن الواحد.
  Future<PermissionStatus> phoneStatus() => Permission.phone.status;

  Future<PermissionStatus> requestPhone() => Permission.phone.request();

  /// إعدادات التطبيق في النظام — الطريق الوحيد عند الرفض النهائي.
  Future<bool> openSettings() => openAppSettings();

  /// هل خدمة زر الصوت (إمكانية الوصول) مفعّلة؟
  Future<bool> accessibilityEnabled() async {
    try {
      return await _phone.invokeMethod<bool>('isAccessibilityEnabled') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<void> openAccessibilitySettings() async {
    try {
      await _phone.invokeMethod('openAccessibilitySettings');
    } catch (_) {}
  }
}
