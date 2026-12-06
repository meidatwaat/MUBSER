package com.mubser.mubser

import android.accessibilityservice.AccessibilityService
import android.content.Intent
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
            event.action == KeyEvent.ACTION_DOWN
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
        startActivity(intent)
    }
}
