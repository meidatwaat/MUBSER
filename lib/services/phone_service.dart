import 'package:flutter/services.dart';

/// خط اتصال واحد (شريحة SIM) كما يراه أندرويد.
class CallLine {
  final String id;
  final String label;
  const CallLine({required this.id, required this.label});
}

/// الاتصال المباشر عبر TelecomManager في أندرويد — لا شاشة اتصال
/// تنتظر ضغطة زر. غلاف صغير قابل للاستبدال في الاختبارات.
class PhoneService {
  static const _channel = MethodChannel('mubser/phone');

  /// خطوط الاتصال المتاحة (الشرائح). تحتاج إذن حالة الهاتف؛
  /// بلا الإذن أو على منصة أخرى ترجع قائمة فارغة.
  Future<List<CallLine>> callLines() async {
    try {
      final raw = await _channel.invokeListMethod<dynamic>('getCallLines');
      return [
        for (final item in raw ?? const [])
          if (item is Map)
            CallLine(
              id: '${item['id'] ?? ''}',
              label: '${item['label'] ?? ''}'.trim(),
            ),
      ];
    } catch (_) {
      return const [];
    }
  }

  /// بدء المكالمة فوراً، على [line] إن اختير، وإلا على الخط الوحيد/الافتراضي.
  Future<bool> placeCall(String phone, {CallLine? line}) async {
    try {
      return await _channel.invokeMethod<bool>('placeCallDirect', {
            'phone': phone,
            'lineId': line?.id,
          }) ??
          false;
    } catch (_) {
      return false;
    }
  }

  /// إنهاء المكالمة الجارية (TelecomManager.endCall، إذن الرد على المكالمات).
  Future<bool> endCall() async {
    try {
      return await _channel.invokeMethod<bool>('endCall') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isInCall() async {
    try {
      return await _channel.invokeMethod<bool>('isInCall') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// إرجاع مُبصر للمقدمة بعد انتهاء المكالمة.
  Future<void> bringToFront() async {
    try {
      await _channel.invokeMethod('bringToFront');
    } catch (_) {}
  }
}
