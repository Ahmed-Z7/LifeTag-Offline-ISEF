package com.example.lifetag_mobile

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.util.Log
import androidx.core.app.NotificationCompat

class EmergencyAlarmService : Service() {
    private var mediaPlayer: MediaPlayer? = null
    private var vibrator: Vibrator? = null
    private var screenWakeLock: PowerManager.WakeLock? = null
    private val timeoutHandler = Handler(Looper.getMainLooper())
    private val safetyStopRunnable = Runnable {
        Log.d("LifeTagSOS", "120s safety timeout reached; stopping SOS alarm service.")
        EmergencyAlarmState.clearPendingEmergency(this)
        stopSelf()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == ACTION_STOP) {
            stopAlarmAndSelf()
            return START_NOT_STICKY
        }

        val sessionId = intent?.getStringExtra(EmergencyAlarmState.EXTRA_SESSION_ID) ?: ""
        val tagGuid = intent?.getStringExtra(EmergencyAlarmState.EXTRA_TAG_GUID) ?: ""
        val latitude = intent?.getStringExtra(EmergencyAlarmState.EXTRA_LATITUDE) ?: "0"
        val longitude = intent?.getStringExtra(EmergencyAlarmState.EXTRA_LONGITUDE) ?: "0"
        val timestamp = intent?.getStringExtra(EmergencyAlarmState.EXTRA_TIMESTAMP) ?: ""

        ensureAlarmNotificationChannel()

        val fullScreenIntent = Intent(this, MainActivity::class.java).apply {
            this.flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                Intent.FLAG_ACTIVITY_CLEAR_TOP or
                Intent.FLAG_ACTIVITY_SINGLE_TOP
            putExtra(EmergencyAlarmState.EXTRA_SOS_EMERGENCY, true)
            putExtra(EmergencyAlarmState.EXTRA_SESSION_ID, sessionId)
            putExtra(EmergencyAlarmState.EXTRA_TAG_GUID, tagGuid)
            putExtra(EmergencyAlarmState.EXTRA_LATITUDE, latitude)
            putExtra(EmergencyAlarmState.EXTRA_LONGITUDE, longitude)
            putExtra(EmergencyAlarmState.EXTRA_TIMESTAMP, timestamp)
        }

        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val fullScreenPendingIntent = PendingIntent.getActivity(
            this,
            9911,
            fullScreenIntent,
            pendingFlags
        )

        val silenceIntent = Intent(this, EmergencyActionReceiver::class.java).apply {
            action = EmergencyActionReceiver.ACTION_SILENCE
        }
        val silencePendingIntent = PendingIntent.getBroadcast(
            this,
            9912,
            silenceIntent,
            pendingFlags
        )

        val notification = NotificationCompat.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.mipmap.launcher_icon)
            .setContentTitle("LIFE TAG SOS ALERT")
            .setContentText("Emergency triggered! Tap to open & respond.")
            .setCategory(NotificationCompat.CATEGORY_CALL)
            .setPriority(NotificationCompat.PRIORITY_MAX)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setOngoing(true)
            .setAutoCancel(false)
            .setContentIntent(fullScreenPendingIntent)
            .setFullScreenIntent(fullScreenPendingIntent, true)
            .addAction(0, "SILENCE", silencePendingIntent)
            .build()

        startForeground(NOTIFICATION_ID, notification)

        wakeScreen()
        startAlarmAudio()
        startAlarmVibration()

        timeoutHandler.removeCallbacks(safetyStopRunnable)
        timeoutHandler.postDelayed(safetyStopRunnable, 120_000L)

        // Best-effort direct launch when system allows (e.g. if overlay/exemption is granted);
        // when screen is locked, setFullScreenIntent above handles launching MainActivity cleanly.
        try {
            startActivity(fullScreenIntent)
        } catch (e: Exception) {
            Log.d("LifeTagSOS", "Direct startActivity skipped by background restriction; fullScreenIntent active: ${e.message}")
        }

        return START_NOT_STICKY
    }

    private fun ensureAlarmNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val manager = getSystemService(NotificationManager::class.java) ?: return
            val existing = manager.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
                val channel = NotificationChannel(
                    CHANNEL_ID,
                    "Emergency SOS Alarm",
                    NotificationManager.IMPORTANCE_HIGH
                ).apply {
                    description = "Full-screen alarm & call-priority emergency notifications"
                    lockscreenVisibility = Notification.VISIBILITY_PUBLIC
                    setBypassDnd(true)
                    enableVibration(true)
                    setSound(null, null) // Alarm audio is driven directly via USAGE_ALARM MediaPlayer
                }
                manager.createNotificationChannel(channel)
            }
        }
    }

    @Suppress("DEPRECATION")
    private fun wakeScreen() {
        try {
            if (screenWakeLock?.isHeld == true) {
                screenWakeLock?.release()
            }
            val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
            screenWakeLock = pm.newWakeLock(
                PowerManager.SCREEN_BRIGHT_WAKE_LOCK or
                    PowerManager.ACQUIRE_CAUSES_WAKEUP or
                    PowerManager.ON_AFTER_RELEASE,
                "lifetag:sos_screen_wake"
            )
            screenWakeLock?.acquire(15_000L)
        } catch (e: Exception) {
            Log.e("LifeTagSOS", "Failed to acquire screen wake lock: ${e.message}")
        }
    }

    private fun startAlarmAudio() {
        if (mediaPlayer?.isPlaying == true) return
        try {
            mediaPlayer?.release()
            val mp = MediaPlayer()
            val afd = resources.openRawResourceFd(R.raw.alarm)
            mp.setDataSource(afd.fileDescriptor, afd.startOffset, afd.length)
            afd.close()

            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
            )
            mp.isLooping = true
            mp.setVolume(1.0f, 1.0f)
            mp.prepare()
            mp.start()
            mediaPlayer = mp
        } catch (e: Exception) {
            Log.e("LifeTagSOS", "Native alarm MediaPlayer error: ${e.message}")
        }
    }

    private fun startAlarmVibration() {
        try {
            val vib = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val vm = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as? VibratorManager
                vm?.defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as? Vibrator
            }
            vibrator = vib ?: return

            val pattern = longArrayOf(0, 600, 400, 600, 800)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                val effect = VibrationEffect.createWaveform(pattern, 0)
                val attrs = AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                    .build()
                @Suppress("DEPRECATION")
                vib.vibrate(effect, attrs)
            } else {
                @Suppress("DEPRECATION")
                vib.vibrate(pattern, 0)
            }
        } catch (e: Exception) {
            Log.e("LifeTagSOS", "Native vibration error: ${e.message}")
        }
    }

    private fun stopAlarmAndSelf() {
        timeoutHandler.removeCallbacks(safetyStopRunnable)
        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {
        }
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {
        }
        mediaPlayer = null

        try {
            vibrator?.cancel()
        } catch (_: Exception) {
        }
        vibrator = null

        try {
            if (screenWakeLock?.isHeld == true) {
                screenWakeLock?.release()
            }
        } catch (_: Exception) {
        }
        screenWakeLock = null

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
            stopForeground(STOP_FOREGROUND_REMOVE)
        } else {
            @Suppress("DEPRECATION")
            stopForeground(true)
        }
        stopSelf()
    }

    override fun onDestroy() {
        stopAlarmAndSelf()
        super.onDestroy()
    }

    companion object {
        const val CHANNEL_ID = "sos_alarm_v2"
        const val NOTIFICATION_ID = 9911
        private const val ACTION_STOP = "com.example.lifetag_mobile.STOP_ALARM"

        fun createStartIntent(
            context: Context,
            sessionId: String,
            tagGuid: String,
            latitude: String,
            longitude: String,
            timestamp: String
        ): Intent {
            return Intent(context, EmergencyAlarmService::class.java).apply {
                putExtra(EmergencyAlarmState.EXTRA_SESSION_ID, sessionId)
                putExtra(EmergencyAlarmState.EXTRA_TAG_GUID, tagGuid)
                putExtra(EmergencyAlarmState.EXTRA_LATITUDE, latitude)
                putExtra(EmergencyAlarmState.EXTRA_LONGITUDE, longitude)
                putExtra(EmergencyAlarmState.EXTRA_TIMESTAMP, timestamp)
            }
        }

        fun createStopIntent(context: Context): Intent {
            return Intent(context, EmergencyAlarmService::class.java).apply {
                action = ACTION_STOP
            }
        }
    }
}
