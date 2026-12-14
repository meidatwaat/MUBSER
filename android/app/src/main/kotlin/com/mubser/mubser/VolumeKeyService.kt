package com.mubser.mubser

import android.accessibilityservice.AccessibilityService
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.KeyEvent
import android.view.accessibility.AccessibilityEvent

/**
 * خدمة إمكانية الوصول — فتح مُبصر بثلاث ضغطات على زر تعلية الصوت.
 *
 * يعمل فقط بعد أن يفعّل المستخدم الخدمة من:
 * الإعدادات > إمكانية الوصول > مُبصر (الخدمات المثبتة).
 *
 * المنطق: 3 ضغطات على زر رفع الصوت خلال 1500 مللي ثانية -> فتح التطبيق.
 * الضغطتان الأوليان تصلان للنظام بشكل طبيعي (يرفع الصوت كالمعتاد)،
 * والثالثة تُستهلك حتى لا يرتفع الصوت مرة إضافية عند الفتح.
 */
class VolumeKeyService : AccessibilityService() {

    private val pressTimes = ArrayDeque<Long>()
    private val windowMs = 1500L
    private val requiredPresses = 3

    override fun onServiceConnected() {
        super.onServiceConnected()
        val info = serviceInfo
        info.flags = info.flags or
            android.accessibilityservice.AccessibilityServiceInfo.FLAG_REQUEST_FILTER_KEY_EVENTS
        serviceInfo = info
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        // لا نحتاج أحداث واجهة؛ نعتمد على مفاتيح الصوت فقط.
    }

    override fun onInterrupt() {}

    override fun onKeyEvent(event: KeyEvent): Boolean {
        if (event.keyCode == KeyEvent.KEYCODE_VOLUME_UP &&
            event.action == KeyEvent.ACTION_DOWN &&
            event.repeatCount == 0 // ضغطة طويلة واحدة لا تُحسب ثلاثاً
        ) {
            val now = System.currentTimeMillis()
            pressTimes.addLast(now)
            while (pressTimes.isNotEmpty() && now - pressTimes.first() > windowMs) {
                pressTimes.removeFirst()
            }
            if (pressTimes.size >= requiredPresses) {
                pressTimes.clear()
                openMubser()
                return true // استهلاك الضغطة الثالثة فقط
            }
        }
        return false
    }

    private fun openMubser() {
        val intent = packageManager.getLaunchIntentForPackage(packageName)?.apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
        } ?: return
        // خدمة إمكانية الوصول مرتبطة بالنظام، والفتح المباشر هو الطريق
        // الأساسي. إن حجب النظام/الشركة الفتح من الخلفية أو كانت الشاشة
        // مقفولة، إشعار ملء الشاشة التالي يفتح التطبيق أو يظهر تنبيهاً
        // بضغطة واحدة، ثم يُلغى بعد ثوانٍ حتى لا يبقى معلقاً.
        try {
            startActivity(intent)
        } catch (e: Exception) {
            // يكمل إشعار ملء الشاشة أدناه
        }
        showFullScreenNotification(intent)
    }

    private fun showFullScreenNotification(intent: Intent) {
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
                7,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                Notification.Builder(this, channelId)
            } else {
                @Suppress("DEPRECATION")
                Notification.Builder(this)
            }
            val notification = builder
                .setSmallIcon(android.R.drawable.ic_dialog_info)
                .setContentTitle("مُبصر")
                .setContentText("اضغط لفتح مُبصر")
                .setCategory(Notification.CATEGORY_CALL)
                .setPriority(Notification.PRIORITY_HIGH)
                .setAutoCancel(true)
                .setContentIntent(pending)
                .setFullScreenIntent(pending, true)
                .build()
            manager.notify(7, notification)
            Handler(Looper.getMainLooper()).postDelayed(
                { manager.cancel(7) },
                4000L,
            )
        } catch (e: Exception) {
            // الفتح المباشر أعلاه يبقى الطريق الأساسي
        }
    }
}
