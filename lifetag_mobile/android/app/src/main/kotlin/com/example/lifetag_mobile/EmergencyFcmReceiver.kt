package com.example.lifetag_mobile

import android.app.ActivityManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.PowerManager
import android.util.Log
import androidx.core.content.ContextCompat

class EmergencyFcmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val extras = intent.extras ?: return
        val type = extras.getString("type")
        if (type != "emergency") return

        val sessionId = extras.getString("sessionId") ?: return
        val tagGuid = extras.getString("tagGuid") ?: ""
        val latitude = extras.getString("latitude") ?: "0"
        val longitude = extras.getString("longitude") ?: "0"
        val timestamp = extras.getString("timestamp") ?: ""

        Log.d("LifeTagSOS", "Native FCM emergency broadcast received for session $sessionId")

        // When the Flutter app is actively in foreground and unlocked, let Flutter handle foreground flow
        if (isAppInForeground(context) && !isScreenLocked(context)) {
            Log.d("LifeTagSOS", "App is in foreground and unlocked; skipping native service.")
            return
        }

        if (EmergencyAlarmState.isSessionHandled(context, sessionId)) {
            Log.d("LifeTagSOS", "Session $sessionId already triggered/handled; skipping duplicate.")
            return
        }

        EmergencyAlarmState.savePendingEmergency(
            context = context,
            sessionId = sessionId,
            tagGuid = tagGuid,
            latitude = latitude,
            longitude = longitude,
            timestamp = timestamp
        )

        // Short CPU wakelock to ensure ForegroundService starts reliably from Doze/killed state
        val powerManager = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val wakeLock = powerManager?.newWakeLock(
            PowerManager.PARTIAL_WAKE_LOCK,
            "lifetag:fcm_sos_wakelock"
        )
        wakeLock?.acquire(10_000L)

        try {
            val serviceIntent = EmergencyAlarmService.createStartIntent(
                context = context,
                sessionId = sessionId,
                tagGuid = tagGuid,
                latitude = latitude,
                longitude = longitude,
                timestamp = timestamp
            )
            ContextCompat.startForegroundService(context, serviceIntent)
        } finally {
            if (wakeLock?.isHeld == true) {
                wakeLock.release()
            }
        }
    }

    private fun isAppInForeground(context: Context): Boolean {
        val am = context.getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager ?: return false
        val appProcesses = am.runningAppProcesses ?: return false
        val packageName = context.packageName
        for (process in appProcesses) {
            if (process.processName == packageName &&
                process.importance == ActivityManager.RunningAppProcessInfo.IMPORTANCE_FOREGROUND
            ) {
                return true
            }
        }
        return false
    }

    private fun isScreenLocked(context: Context): Boolean {
        val km = context.getSystemService(Context.KEYGUARD_SERVICE) as? android.app.KeyguardManager
        val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager
        val keyguardLocked = km?.isKeyguardLocked == true
        val screenOff = pm?.isInteractive == false
        return keyguardLocked || screenOff
    }
}
