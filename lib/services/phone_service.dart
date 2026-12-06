import 'dart:io';

import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

/// قناة المنصة للوظائف التي تحتاج كوداً أصلياً (أندرويد):
/// فتح التطبيقات، التحكم في الواي فاي/البلوتوث/الكشاف/الصوت، إدارة المكالمات،
/// وفحص حالة خدمة إمكانية الوصول ووصول الإشعارات.
/// على iOS تعيد الدوال "unsupported" ويتصرف التطبيق ببديل آمن.
class PhoneService {
  static const _channel = MethodChannel('mubser/phone');

  static Future<T?> _invoke<T>(String method, [dynamic args]) async {
    if (!Platform.isAndroid) return null;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }

  /// فتح تطبيق بالحزمة (أندرويد) — يعيد true إذا نجح.
  static Future<bool> launchAppByPackage(String packageName) async {
    final ok = await _invoke<bool>('launchApp', {'package': packageName});
    return ok == true;
  }

  /// فتح تطبيق بالاسم الظاهر (مثلاً "يوتيوب") — يبحث في التطبيقات المثبتة.
  static Future<bool> launchAppByLabel(String label) async {
    final ok = await _invoke<bool>('launchAppByLabel', {'label': label});
    return ok == true;
  }

  /// قائمة التطبيقات القابلة للفتح: [{label, package}].
  static Future<List<Map<String, String>>> installedApps() async {
    final list = await _invoke<List>('getInstalledApps') ?? [];
    return list
        .whereType<Map>()
        .map((m) => {
              'label': (m['label'] ?? '').toString(),
              'package': (m['package'] ?? '').toString(),
            })
        .where((m) => m['label']!.isNotEmpty)
        .toList();
  }

  /// تشغيل/إيقاف الواي فاي. على أندرويد 10+ يفتح لوحة الإعدادات بدلاً من ذلك.
  static Future<bool> setWifi(bool enable) async {
    final ok = await _invoke<bool>('setWifi', {'enable': enable});
    return ok == true;
  }

  /// تشغيل/إيقاف البلوتوث.
  static Future<bool> setBluetooth(bool enable) async {
    final ok = await _invoke<bool>('setBluetooth', {'enable': enable});
    return ok == true;
  }

  /// تشغيل/إيقاف الكشاف.
  static Future<bool> setFlashlight(bool enable) async {
    final ok = await _invoke<bool>('setFlashlight', {'enable': enable});
    return ok == true;
  }

  /// رفع/خفض صوت الوسائط.
  static Future<bool> adjustVolume({required bool up}) async {
    final ok = await _invoke<bool>('adjustVolume', {'up': up});
    return ok == true;
  }

  /// الرد على مكالمة واردة (أندرويد 8+).
  static Future<bool> answerCall() async {
    final ok = await _invoke<bool>('answerCall');
    return ok == true;
  }

  /// إنهاء المكالمة الحالية (أندرويد 9+).
  static Future<bool> endCall() async {
    final ok = await _invoke<bool>('endCall');
    return ok == true;
  }

  /// هل خدمة إمكانية الوصول (ثلاث ضغطات على زر الصوت) مفعّلة؟
  static Future<bool> isAccessibilityEnabled() async {
    final ok = await _invoke<bool>('isAccessibilityEnabled');
    return ok == true;
  }

  /// هل وصول الإشعارات (لقراءة واتساب) مفعّل؟
  static Future<bool> isNotificationAccessEnabled() async {
    final ok = await _invoke<bool>('isNotificationAccessEnabled');
    return ok == true;
  }

  static Future<void> openAccessibilitySettings() async {
    await _invoke('openAccessibilitySettings');
  }

  static Future<void> openNotificationSettings() async {
    await _invoke('openNotificationSettings');
  }

  static Future<void> openWifiSettings() async {
    await _invoke('openWifiSettings');
  }

  static Future<void> openBluetoothSettings() async {
    await _invoke('openBluetoothSettings');
  }

  /// إجراء مكالمة هاتفية (يفتح شاشة الاتصال — يعمل على أندرويد و iOS).
  static Future<bool> makeCall(String phone) async {
    final uri = Uri(scheme: 'tel', path: phone);
    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri);
      }
    } catch (_) {}
    return false;
  }

  /// فتح رابط/موقع في المتصفح.
  static Future<bool> openUrl(String url) async {
    var u = url.trim();
    if (!u.startsWith('http')) u = 'https://$u';
    final uri = Uri.parse(u);
    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {}
    return false;
  }

  /// بحث في جوجل.
  static Future<bool> webSearch(String query) async {
    final uri = Uri.https(
      'www.google.com',
      '/search',
      {'q': query},
    );
    try {
      return await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      return false;
    }
  }
}
