package com.mubser.mubser

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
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
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.provider.Settings
import android.telecom.PhoneAccount
import android.telecom.TelecomManager
import android.telephony.SubscriptionInfo
import android.telephony.SubscriptionManager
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
                "getCallLines" -> result.success(callLines())
                "placeCallDirect" -> {
                    val phone = call.argument<String>("phone") ?: ""
                    result.success(placeCallDirect(phone, call.argument<String>("lineId")))
                }
                "isInCall" -> result.success(isInCall())
                "bringToFront" -> {
                    bringToFront()
                    result.success(true)
                }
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

    // ---------- الاتصال المباشر ----------

    private fun hasPermission(name: String): Boolean =
        checkSelfPermission(name) == PackageManager.PERMISSION_GRANTED

    private fun telecom(): TelecomManager =
        getSystemService(Context.TELECOM_SERVICE) as TelecomManager

    /// خط واحد جاهز للعرض والاتصال: اسمه كما يعرضه الهاتف،
    /// ومقبض حسابه في Telecom إن وُجد.
    private class CallLineInfo(
        val id: String,
        val label: String,
        val handle: android.telecom.PhoneAccountHandle?,
    )

    private fun lineId(handle: android.telecom.PhoneAccountHandle): String =
        "${handle.componentName.flattenToString()}|${handle.id}"

    /// مقابض حسابات الاتصال من Telecom. في 1.0.8 كنا نعتمد على
    /// callCapablePhoneAccounts وحدها ونرمي كل حساب لا يقرأه
    /// getPhoneAccount أو لا يعلن مخطط tel؛ فإن رجعت القائمة فارغة
    /// اتصلنا بلا مقبض، فأظهر النظام منتقي الشرائح بنفسه بلا أي
    /// إرشاد صوتي. الآن لا نرمي مقبضاً لمجرد تعذر
    /// قراءة حسابه، والشرائح نفسها تأتي من SubscriptionManager.
    private fun telecomHandles(): List<android.telecom.PhoneAccountHandle> {
        if (!hasPermission(Manifest.permission.READ_PHONE_STATE)) return emptyList()
        val tel = telecom()
        val byId = LinkedHashMap<String, android.telecom.PhoneAccountHandle>()
        try {
            tel.callCapablePhoneAccounts.forEach { byId[lineId(it)] = it }
        } catch (e: Exception) {
            // الاشتراكات أدناه تبقى مصدر أسماء الخطوط
        }
        val readable = byId.values.map { handle ->
            handle to try {
                tel.getPhoneAccount(handle)
            } catch (e: Exception) {
                null
            }
        }.filter { (_, account) ->
            account == null ||
                account.supportedUriSchemes.contains(PhoneAccount.SCHEME_TEL)
        }
        val sims = readable.filter { (_, account) ->
            account?.hasCapabilities(PhoneAccount.CAPABILITY_SIM_SUBSCRIPTION) == true
        }
        return (if (sims.isNotEmpty()) sims else readable).map { it.first }
    }

    /// الشرائح الفعالة بترتيب فتحاتها، بأسماء شركاتها كما يعرضها
    /// الهاتف. READ_PHONE_STATE تكفي؛ لا نقرأ أرقام الشرائح.
    private fun subscriptions(): List<SubscriptionInfo> {
        if (!hasPermission(Manifest.permission.READ_PHONE_STATE)) return emptyList()
        return try {
            val manager = getSystemService(Context.TELEPHONY_SUBSCRIPTION_SERVICE)
                as SubscriptionManager
            (manager.activeSubscriptionInfoList ?: emptyList())
                .sortedBy { it.simSlotIndex }
        } catch (e: Exception) {
            emptyList()
        }
    }

    private fun accountLabel(handle: android.telecom.PhoneAccountHandle?): String {
        if (handle == null) return ""
        return try {
            telecom().getPhoneAccount(handle)?.label?.toString()?.trim() ?: ""
        } catch (e: Exception) {
            ""
        }
    }

    /// الخطوط: شريحة لكل اشتراك فعال، مقترنة بمقبض Telecom الخاص بها
    /// (معرّف مقبض الهاتف في أندرويد هو رقم الاشتراك نفسه، والباقي
    /// يُقترن بالترتيب). بلا اشتراكات مرئية نرجع لمقابض Telecom وحدها.
    private fun callLineInfos(): List<CallLineInfo> {
        val handles = telecomHandles().toMutableList()
        val subs = subscriptions()
        if (subs.isEmpty()) {
            return handles.map { CallLineInfo(lineId(it), accountLabel(it), it) }
        }
        val matched = subs.map { sub ->
            val handle = handles.firstOrNull { it.id == sub.subscriptionId.toString() }
            if (handle != null) handles.remove(handle)
            sub to handle
        }
        return matched.map { (sub, exact) ->
            val handle = exact ?: handles.firstOrNull()?.also { handles.remove(it) }
            val label = listOf(
                sub.carrierName?.toString()?.trim() ?: "",
                sub.displayName?.toString()?.trim() ?: "",
                accountLabel(handle),
            ).firstOrNull { it.isNotEmpty() } ?: ""
            CallLineInfo(
                handle?.let { lineId(it) } ?: "sub:${sub.subscriptionId}",
                label,
                handle,
            )
        }
    }

    private fun callLines(): List<Map<String, String>> =
        callLineInfos().map { mapOf("id" to it.id, "label" to it.label) }

    /// مكالمة مباشرة بلا شاشة اتصال: CALL_PHONE + مقبض الخط المختار
    /// في EXTRA_PHONE_ACCOUNT_HANDLE، فلا يظهر منتقي شرائح النظام.
    /// خط مختار بلا مقبض معروف يفشل بصراحة بدلاً من الاتصال بخط آخر
    /// أو ترك المنتقي يظهر بلا إرشاد.
    private fun placeCallDirect(phone: String, lineId: String?): Boolean {
        if (phone.isBlank() || !hasPermission(Manifest.permission.CALL_PHONE)) {
            return false
        }
        return try {
            val extras = Bundle()
            if (lineId != null) {
                val infos = callLineInfos()
                val handle = infos.firstOrNull { it.id == lineId }?.handle
                if (handle == null && infos.size > 1) return false
                if (handle != null) {
                    extras.putParcelable(
                        TelecomManager.EXTRA_PHONE_ACCOUNT_HANDLE,
                        handle,
                    )
                }
            }
            telecom().placeCall(Uri.fromParts(PhoneAccount.SCHEME_TEL, phone, null), extras)
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun isInCall(): Boolean {
        if (!hasPermission(Manifest.permission.READ_PHONE_STATE)) return false
        return try {
            telecom().isInCall
        } catch (e: Exception) {
            false
        }
    }

    /// الرجوع لمُبصر بعد المكالمة. الفتح المباشر قد يحجبه أندرويد
    /// من الخلفية عند بعض الشركات، فإشعار ملء الشاشة احتياطي ويُلغى
    /// بعد ثوانٍ.
    private fun bringToFront() {
        val intent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
        } ?: return
        try {
            startActivity(intent)
        } catch (e: Exception) {
            // يكمل إشعار ملء الشاشة أدناه
        }
        try {
            val manager =
                getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            val channelId = "mubser_open"
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                manager.createNotificationChannel(
                    NotificationChannel(
                        channelId,
                        "فتح مُبصر",
                        NotificationManager.IMPORTANCE_HIGH,
                    ),
                )
            }
            val pending = PendingIntent.getActivity(
                this,
                8,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(this, channelId)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(this)
            }
            manager.notify(
                8,
                builder
                    .setSmallIcon(android.R.drawable.ic_dialog_info)
                    .setContentTitle("مُبصر")
                    .setContentText("انتهت المكالمة، اضغط لفتح مُبصر")
                    .setCategory(Notification.CATEGORY_CALL)
                    .setPriority(Notification.PRIORITY_HIGH)
                    .setAutoCancel(true)
                    .setContentIntent(pending)
                    .setFullScreenIntent(pending, true)
                    .build(),
            )
            Handler(Looper.getMainLooper()).postDelayed({ manager.cancel(8) }, 4000L)
        } catch (e: Exception) {
            // الفتح المباشر أعلاه يبقى الطريق الأساسي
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
