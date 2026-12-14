package com.mubser.mubser

import android.bluetooth.BluetoothAdapter
import android.bluetooth.BluetoothManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.hardware.camera2.CameraManager
import android.media.AudioManager
import android.net.Uri
import android.net.wifi.WifiManager
import android.os.Build
import android.provider.Settings
import android.telecom.TelecomManager
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.json.JSONArray
import java.io.File

/**
 * MainActivity — قناة المنصة (mubser/phone):
 * فتح التطبيقات، الواي فاي/البلوتوث/الكشاف/الصوت، الرد على المكالمات وإنهاؤها،
 * وفحص حالة خدمة إمكانية الوصول (ثلاث ضغطات على زر الصوت) ووصول الإشعارات.
 *
 * ملاحظة: أندرويد 10+ يمنع التطبيقات العادية من تبديل الواي فاي/البلوتوث
 * مباشرة، لذلك نفتح لوحة إعدادات النظام في هذه الحالة.
 */
class MainActivity : FlutterActivity() {
    private val channelName = "mubser/phone"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            channelName,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "launchApp" -> {
                    val pkg = call.argument<String>("package") ?: ""
                    result.success(launchApp(pkg))
                }
                "launchAppByLabel" -> {
                    val label = call.argument<String>("label") ?: ""
                    result.success(launchAppByLabel(label))
                }
                "getInstalledApps" -> result.success(installedApps())
                "setWifi" -> {
                    val enable = call.argument<Boolean>("enable") ?: true
                    result.success(setWifi(enable))
                }
                "setBluetooth" -> {
                    val enable = call.argument<Boolean>("enable") ?: true
                    result.success(setBluetooth(enable))
                }
                "setFlashlight" -> {
                    val enable = call.argument<Boolean>("enable") ?: true
                    result.success(setFlashlight(enable))
                }
                "adjustVolume" -> {
                    val up = call.argument<Boolean>("up") ?: true
                    result.success(adjustVolume(up))
                }
                "answerCall" -> result.success(answerCall())
                "endCall" -> result.success(endCall())
                "isAccessibilityEnabled" -> result.success(isAccessibilityEnabled())
                "isNotificationAccessEnabled" -> result.success(isNotificationAccessEnabled())
                "openAccessibilitySettings" -> {
                    startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    result.success(true)
                }
                "openNotificationSettings" -> {
                    startActivity(Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    result.success(true)
                }
                "openWifiSettings" -> {
                    startActivity(Intent(Settings.ACTION_WIFI_SETTINGS))
                    result.success(true)
                }
                "openBluetoothSettings" -> {
                    startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
        // قناة واتساب: قراءة آخر الرسائل المحفوظة من مستمع الإشعارات
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "mubser/whatsapp",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getRecentMessages" -> result.success(recentWhatsappMessages())
                else -> result.notImplemented()
            }
        }
        // قناة التحديث الذاتي: تثبيت APK منزّل من GitHub Releases
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "mubser/update",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "installApk" -> {
                    val path = call.argument<String>("path") ?: ""
                    result.success(installApk(path))
                }
                "getAppVersion" -> result.success(appVersion())
                "canInstallPackages" -> result.success(canInstallPackages())
                "openInstallSettings" -> {
                    openInstallSettings()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun recentWhatsappMessages(): List<Map<String, Any>> {
        val prefs = getSharedPreferences(
            WhatsAppListenerService.PREFS_NAME,
            Context.MODE_PRIVATE,
        )
        val json = prefs.getString(WhatsAppListenerService.KEY_MESSAGES, "[]") ?: "[]"
        val out = mutableListOf<Map<String, Any>>()
        try {
            val arr = JSONArray(json)
            for (i in 0 until arr.length()) {
                val o = arr.getJSONObject(i)
                out.add(
                    mapOf(
                        "sender" to o.optString("sender", ""),
                        "text" to o.optString("text", ""),
                        "time" to o.optLong("time", 0L),
                    ),
                )
            }
        } catch (e: Exception) {
            // ملف تالف -> قائمة فارغة
        }
        return out
    }

    private fun launchApp(packageName: String): Boolean {
        return try {
            val intent = packageManager.getLaunchIntentForPackage(packageName)
                ?: return false
            intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun launchAppByLabel(label: String): Boolean {
        val target = label.trim().lowercase()
        for (app in installedApps()) {
            val appLabel = (app["label"] ?: "").lowercase()
            if (appLabel == target || appLabel.contains(target)) {
                return launchApp(app["package"] ?: "")
            }
        }
        return false
    }

    private fun installedApps(): List<Map<String, String>> {
        val pm = packageManager
        val mainIntent = Intent(Intent.ACTION_MAIN, null).apply {
            addCategory(Intent.CATEGORY_LAUNCHER)
        }
        val resolveInfos = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            pm.queryIntentActivities(
                mainIntent,
                PackageManager.ResolveInfoFlags.of(PackageManager.MATCH_ALL.toLong()),
            )
        } else {
            @Suppress("DEPRECATION")
            pm.queryIntentActivities(mainIntent, 0)
        }
        return resolveInfos
            .mapNotNull { info ->
                val label = info.loadLabel(pm)?.toString() ?: return@mapNotNull null
                val pkg = info.activityInfo.packageName
                mapOf("label" to label, "package" to pkg)
            }
            .sortedBy { it["label"] }
    }

    @Suppress("DEPRECATION")
    private fun setWifi(enable: Boolean): Boolean {
        return try {
            val wifi = applicationContext.getSystemService(Context.WIFI_SERVICE) as WifiManager
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                // setWifiEnabled تعيد Boolean (نجاح/فشل) — نستخدم صيغة الدالة لا الخاصية
                wifi.setWifiEnabled(enable)
            } else {
                // أندرويد 10+: التبديل المباشر محظور — افتح لوحة النظام
                startActivity(Intent(Settings.Panel.ACTION_WIFI))
                false
            }
        } catch (e: Exception) {
            false
        }
    }

    @Suppress("DEPRECATION")
    private fun setBluetooth(enable: Boolean): Boolean {
        return try {
            val btManager = getSystemService(Context.BLUETOOTH_SERVICE) as BluetoothManager
            val adapter: BluetoothAdapter? = btManager.adapter
            if (adapter == null) return false
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) {
                if (enable) adapter.enable() else adapter.disable()
            } else {
                // أندرويد 13+: التبديل المباشر محظور — افتح إعدادات البلوتوث
                startActivity(Intent(Settings.ACTION_BLUETOOTH_SETTINGS))
                false
            }
        } catch (e: Exception) {
            false
        }
    }

    private fun setFlashlight(enable: Boolean): Boolean {
        return try {
            val cameraManager = getSystemService(Context.CAMERA_SERVICE) as CameraManager
            val cameraId = cameraManager.cameraIdList.firstOrNull() ?: return false
            cameraManager.setTorchMode(cameraId, enable)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun adjustVolume(up: Boolean): Boolean {
        return try {
            val audio = getSystemService(Context.AUDIO_SERVICE) as AudioManager
            audio.adjustVolume(
                if (up) AudioManager.ADJUST_RAISE else AudioManager.ADJUST_LOWER,
                AudioManager.FLAG_SHOW_UI,
            )
            true
        } catch (e: Exception) {
            false
        }
    }

    @Suppress("DEPRECATION") // acceptRingingCall ما زالت تعمل؛ البديل يتطلب دور مدير مكالمات
    private fun answerCall(): Boolean {
        return try {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return false
            val telecom = getSystemService(Context.TELECOM_SERVICE) as TelecomManager
            telecom.acceptRingingCall()
            true
        } catch (e: Exception) {
            false
        }
    }

    @Suppress("DEPRECATION") // endCall ما زالت تعمل؛ البديل يتطلب دور مدير مكالمات
    private fun endCall(): Boolean {
        return try {
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) return false
            val telecom = getSystemService(Context.TELECOM_SERVICE) as TelecomManager
            telecom.endCall()
        } catch (e: Exception) {
            false
        }
    }

    private fun isAccessibilityEnabled(): Boolean {
        return try {
            val enabledServices = Settings.Secure.getString(
                contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES,
            ) ?: return false
            // النظام قد يختصر اسم الخدمة إلى package/.VolumeKeyService
            enabledServices.split(':').any {
                it == "$packageName/${VolumeKeyService::class.java.name}" ||
                    it == "$packageName/.VolumeKeyService"
            }
        } catch (e: Exception) {
            false
        }
    }

    private fun isNotificationAccessEnabled(): Boolean {
        return try {
            val listeners = Settings.Secure.getString(
                contentResolver,
                "enabled_notification_listeners",
            ) ?: return false
            listeners.contains("$packageName/${WhatsAppListenerService::class.java.name}")
        } catch (e: Exception) {
            false
        }
    }

    // ---------- التحديث الذاتي ----------

    /// رقم إصدار التطبيق المثبت من PackageManager (بدون أي إضافة خارجية).
    private fun appVersion(): Map<String, String> {
        return try {
            val info = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager.getPackageInfo(
                    packageName,
                    PackageManager.PackageInfoFlags.of(0),
                )
            } else {
                @Suppress("DEPRECATION")
                packageManager.getPackageInfo(packageName, 0)
            }
            val code = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                info.longVersionCode.toInt()
            } else {
                @Suppress("DEPRECATION")
                info.versionCode
            }
            mapOf(
                "version" to (info.versionName ?: "0.0.0"),
                "buildNumber" to code.toString(),
            )
        } catch (e: Exception) {
            mapOf("version" to "0.0.0", "buildNumber" to "0")
        }
    }

    private fun canInstallPackages(): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            packageManager.canRequestPackageInstalls()
        } else {
            true
        }
    }

    private fun openInstallSettings() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val intent = Intent(Settings.ACTION_MANAGE_UNKNOWN_APP_SOURCES).apply {
                data = Uri.parse("package:$packageName")
            }
            startActivity(intent)
        }
    }

    /// يفتح شاشة تثبيت النظام لملف APK منزّل. أندرويد يجبر المستخدم على
    /// ضغطة "تثبيت" واحدة — لا يمكن تخطيها من التطبيق.
    private fun installApk(path: String): Boolean {
        return try {
            val file = File(path)
            if (!file.exists()) return false
            val uri = FileProvider.getUriForFile(
                this,
                "$packageName.fileprovider",
                file,
            )
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(uri, "application/vnd.android.package-archive")
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            startActivity(intent)
            true
        } catch (e: Exception) {
            false
        }
    }
}
