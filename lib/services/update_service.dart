import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

/// يحدّث مُبصر نفسه من GitHub Releases (تثبيت جانبي — لا يوجد متجر).
/// عند فتح التطبيق يفحص أحدث إصدار، وإن كان أحدث من المثبت ينزّل الـ APK
/// ويفتح شاشة التثبيت. أندرويد يجبر المستخدم على ضغطة "تثبيت" واحدة في
/// شاشة النظام — لا يمكن تخطيها — لكن لا حاجة لتحميل أو تثبيت يدوي بعدها.
///
/// قاعدة الإصدارات: كل تحديث يرفع `version:` في pubspec.yaml (مثلاً 1.0.1+2)
/// وسير العمل (build-apk.yml) ينشر الإصدار بوسم v1.0.1+2، فيكتشفه الفحص.
///
/// رقم الإصدار المثبت يأتي من أندرويد نفسه (PackageManager) عبر قناة
/// mubser/update — لا نعتمد على package_info_plus، لأن إصداره 9.0.1 مبني
/// بـ Kotlin 2.2.0 والمشروع يستخدم Kotlin 1.8.22 (نفس مشكلة flutter_tts).
class UpdateInfo {
  final String tag;
  final String apkUrl;
  const UpdateInfo({required this.tag, required this.apkUrl});
}

/// مزوّد رقم الإصدار المثبت — قابل للحقن في الاختبارات.
typedef InstalledVersionProvider = Future<({String version, int buildNumber})>
    Function();

/// يقارن وسم إصدار مثل v1.0.1+2 بالإصدار المثبت.
/// يرجع true إن كان الوسم أحدث (يقارن أجزاء الإصدار أولاً ثم رقم البناء
/// بعد +). هكذا يكتشف أي رفع مستقبلي ما دام `version:` في pubspec رُفع
/// ووسم الإصدار طابقه، سواء تغيّر x.y.z أو رقم البناء وحده.
bool isNewerVersion(String tag, String currentVersion, int currentBuild) {
  final latest = _parseVersion(tag);
  final current = _parseVersion(currentVersion);
  final length = [
    3,
    latest.parts.length,
    current.parts.length,
  ].reduce((a, b) => a > b ? a : b);
  for (var i = 0; i < length; i++) {
    final latestPart = i < latest.parts.length ? latest.parts[i] : 0;
    final currentPart = i < current.parts.length ? current.parts[i] : 0;
    if (latestPart != currentPart) return latestPart > currentPart;
  }
  final installedBuild = currentBuild > 0 ? currentBuild : current.build;
  return latest.build > installedBuild;
}

({List<int> parts, int build}) _parseVersion(String value) {
  var clean = value.trim();
  if (clean.startsWith('v') || clean.startsWith('V')) {
    clean = clean.substring(1).trim();
  }
  final buildSplit = clean.split('+');
  final core = buildSplit.first.split('-').first;
  return (
    parts: core
        .split('.')
        .map((e) => int.tryParse(e.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0)
        .toList(),
    build: buildSplit.length > 1
        ? int.tryParse(
              buildSplit[1].replaceAll(RegExp(r'[^0-9]'), ''),
            ) ??
            0
        : 0,
  );
}

/// يستخرج وسم الإصدار ورابط الـ APK من رد Releases API.
/// يرجع null إن لم يوجد وسم أو لم يوجد ملف APK في الإصدار.
UpdateInfo? parseLatestRelease(Map<String, dynamic> json) {
  final tag = (json['tag_name'] as String?)?.trim();
  final assets = json['assets'] as List?;
  if (tag == null || tag.isEmpty || assets == null) return null;
  UpdateInfo? firstApk;
  for (final a in assets) {
    if (a is! Map) continue;
    final name = (a['name'] as String?) ?? '';
    final url = (a['browser_download_url'] as String?) ?? '';
    if (!name.toLowerCase().endsWith('.apk') || url.isEmpty) continue;
    final info = UpdateInfo(tag: tag, apkUrl: url);
    if (name == 'MUBSER.apk') return info;
    firstApk ??= info;
  }
  return firstApk;
}

class UpdateService {
  static const _channel = MethodChannel('mubser/update');
  static const _latestReleaseUrl =
      'https://api.github.com/repos/meidatwaat/MUBSER/releases/latest';

  final http.Client _http;
  final InstalledVersionProvider _installedVersion;

  UpdateService({
    http.Client? httpClient,
    InstalledVersionProvider? installedVersion,
  })  : _http = httpClient ?? http.Client(),
        _installedVersion = installedVersion ?? _defaultInstalledVersion;

  /// رقم الإصدار المثبت من أندرويد (PackageManager) عبر قناة المنصة.
  static Future<({String version, int buildNumber})>
      _defaultInstalledVersion() async {
    if (!Platform.isAndroid) return (version: '0.0.0', buildNumber: 0);
    try {
      final map = await _channel.invokeMapMethod<String, dynamic>(
        'getAppVersion',
      );
      final version = map?['version'] as String? ?? '0.0.0';
      final build = int.tryParse('${map?['buildNumber'] ?? 0}') ?? 0;
      return (version: version, buildNumber: build);
    } catch (_) {
      return (version: '0.0.0', buildNumber: 0);
    }
  }

  /// يفحص أحدث إصدار. يرجع (info: التحديث إن وجد، error: true إن تعذر الفحص
  /// بسبب الشبكة أو رد غير مفهوم) — الفحص لا يرمي استثناءات أبداً.
  Future<({UpdateInfo? info, bool error})> checkForUpdate() async {
    try {
      final res = await _http.get(
        Uri.parse(_latestReleaseUrl),
        headers: {
          'Accept': 'application/vnd.github+json',
          'User-Agent': 'MUBSER-app',
        },
      ).timeout(const Duration(seconds: 15));
      if (res.statusCode != 200) return (info: null, error: true);
      final info = parseLatestRelease(
        jsonDecode(res.body) as Map<String, dynamic>,
      );
      if (info == null) return (info: null, error: false);
      final installed = await _installedVersion();
      if (!isNewerVersion(info.tag, installed.version, installed.buildNumber)) {
        return (info: null, error: false);
      }
      return (info: info, error: false);
    } catch (_) {
      return (info: null, error: true);
    }
  }

  /// هل يسمح النظام بتثبيت التطبيقات من مصادر غير معروفة (أندرويد 8+)؟
  Future<bool> canInstallPackages() async {
    if (!Platform.isAndroid) return false;
    try {
      return await _channel.invokeMethod<bool>('canInstallPackages') ?? false;
    } catch (_) {
      return false;
    }
  }

  /// يفتح إعدادات "التثبيت من مصادر غير معروفة" لهذا التطبيق.
  Future<void> openInstallSettings() async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod('openInstallSettings');
    } catch (_) {}
  }

  /// ينزّل الـ APK إلى ملفات التطبيق الخارجية ثم يفتح شاشة التثبيت.
  /// يرجع true إن فُتحت شاشة التثبيت.
  /// [onProgress] يُستدعى مع (المستلَم بالبايت، الإجمالي بالبايت) أثناء
  /// التنزيل لعرض النسبة — لأن ملفاً بحجم ~180 ميجا قد يستغرق دقائق
  /// على إنترنت بطيء، ولا يجوز أن يصمت التطبيق طوال هذه المدة.
  Future<bool> downloadAndInstall(
    String apkUrl, {
    void Function(int received, int total)? onProgress,
  }) async {
    if (!Platform.isAndroid) return false;
    try {
      final dir = await getExternalStorageDirectory();
      if (dir == null) return false;
      final file = File('${dir.path}/MUBSER_update.apk');
      final req = http.Request('GET', Uri.parse(apkUrl));
      final streamed =
          await _http.send(req).timeout(const Duration(minutes: 15));
      if (streamed.statusCode != 200) return false;
      final total = streamed.contentLength ?? 0;
      var received = 0;
      final sink = file.openWrite();
      try {
        await for (final chunk
            in streamed.stream.timeout(const Duration(minutes: 15))) {
          received += chunk.length;
          onProgress?.call(received, total);
          sink.add(chunk);
        }
      } finally {
        await sink.close();
      }
      if (received == 0 || (total > 0 && received != total)) return false;
      final ok = await _channel.invokeMethod<bool>(
        'installApk',
        {'path': file.path},
      );
      return ok == true;
    } catch (_) {
      return false;
    }
  }
}
