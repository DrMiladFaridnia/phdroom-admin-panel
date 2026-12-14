package com.acnoo.adminpro

import android.app.Application
import android.content.Context
import android.util.Log
import com.pushfa.sdk.Pushfa
import com.pushfa.sdk.PushfaConfig

/**
 * مقداردهی Pushfa SDK.
 * فقط کلید عمومی اینجا است؛ کلید خصوصی فقط روی سرور (.env) است.
 */
class App : Application() {

    override fun onCreate() {
        super.onCreate()

        Pushfa.initialize(
            this,
            PushfaConfig(
                apiPublicKey = PUSHFA_PUBLIC_KEY,
                smallIconResId = R.drawable.ic_stat_pushfa,
                notificationChannelId = CHANNEL_ID,
                notificationChannelName = CHANNEL_NAME,
            ),
        ) { result ->
            if (!result.isSuccess) {
                Log.e(TAG, "init http=${result.error?.httpStatus} ${result.error?.message}")
            }
        }

        // هر پیامی که Pushfa نمایش می‌دهد شناسه اعلان را ثبت می‌کند تا پشتیبان نت ملی دوباره نشان ندهد.
        Pushfa.setNotificationListener { message ->
            val id = parseNotificationId(message.additionalData?.get("notification_id"))
            if (id != null) rememberPushfaNotificationId(this, id)
            false // نمایش استاندارد SDK ادامه یابد
        }
    }

    private fun parseNotificationId(raw: Any?): Long? = when (raw) {
        is Number -> raw.toLong()
        is String -> raw.toLongOrNull()
        else -> null
    }

    private fun rememberPushfaNotificationId(context: Context, id: Long) {
        // Flutter shared_preferences کلیدها را با پیشوند flutter. در FlutterSharedPreferences ذخیره می‌کند.
        val prefs = context.getSharedPreferences(FLUTTER_PREFS, MODE_PRIVATE)
        val last = prefs.getLong(LAST_ID_KEY, 0L)
        if (id > last) {
            prefs.edit().putLong(LAST_ID_KEY, id).apply()
        }
    }

    companion object {
        private const val TAG = "HatefPushfa"
        const val PUSHFA_PUBLIC_KEY = "0Mq8eSJadziye2misDLajipRxW"
        const val CHANNEL_ID = "hatef_general"
        const val CHANNEL_NAME = "اعلان‌های بهارنکو پلاس"
        const val FLUTTER_PREFS = "FlutterSharedPreferences"
        const val LAST_ID_KEY = "flutter.pushfa_last_notification_id"
    }
}
