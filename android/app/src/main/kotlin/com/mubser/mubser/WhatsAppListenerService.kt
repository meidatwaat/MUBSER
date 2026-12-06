package com.mubser.mubser

import android.app.Notification
import android.content.Context
import android.content.SharedPreferences
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import org.json.JSONArray
import org.json.JSONObject

/**
 * مستمع إشعارات واتساب — قراءة الرسائل الواردة بصوت مُبصر.
 *
 * يعمل فقط بعد أن يفعّل المستخدم وصول الإشعارات لمُبصر من:
 * الإعدادات > الإشعارات > وصول الإشعارات > مُبصر.
 *
 * ملاحظة مهمة: لا يمكن لأي تطبيق قراءة رسائل واتساب مباشرة من التطبيق نفسه؛
 * الطريقة الوحيدة المتاحة هي قراءة الإشعارات الواردة (المرسل + نص الرسالة).
 * تُحفظ آخر 20 رسالة فقط، ولا تُرسل لأي مكان.
 */
class WhatsAppListenerService : NotificationListenerService() {

    companion object {
        const val PREFS_NAME = "mubser_whatsapp"
        const val KEY_MESSAGES = "recent_messages"
        const val MAX_MESSAGES = 20

        fun saveMessage(context: android.content.Context, sender: String, text: String, time: Long) {
            val prefs: SharedPreferences =
                context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val arr = JSONArray(prefs.getString(KEY_MESSAGES, "[]") ?: "[]")
            val obj = JSONObject().apply {
                put("sender", sender)
                put("text", text)
                put("time", time)
            }            // الأحدث أولاً
            val next = JSONArray().put(obj)
            for (i in 0 until minOf(arr.length(), MAX_MESSAGES - 1)) {
                next.put(arr.get(i))
            }
            prefs.edit().putString(KEY_MESSAGES, next.toString()).apply()
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification) {
        if (sbn.packageName != "com.whatsapp" &&
            sbn.packageName != "com.whatsapp.w4b"
        ) {
            return
        }
        val notification: Notification = sbn.notification
        val extras = notification.extras ?: return
        val sender = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()
            ?.takeIf { it.isNotBlank() } ?: return
        val text = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()
            ?: extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()
            ?: return
        if (text.isBlank()) return
        // تجاهل إشعارات النظام (مثلاً "جارٍ نسخ احتياطي") — الرسائل فقط
        saveMessage(applicationContext, sender, text.trim(), sbn.postTime)
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {}
}
