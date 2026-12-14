package com.example.lifetag_mobile

import android.app.KeyguardManager
import android.app.NotificationManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.view.WindowManager
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val channelName = "com.lifetag/emergency_alarm"
    private var alarmChannel: MethodChannel? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)

        // Allow MainActivity to appear directly over the lockscreen and wake the screen
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O_MR1) {
            setShowWhenLocked(true)
            setTurnScreenOn(true)
        }

        @Suppress("DEPRECATION")
        window.addFlags(
            WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_ALLOW_LOCK_WHILE_SCREEN_ON or
                WindowManager.LayoutParams.FLAG_SHOW_WHEN_LOCKED or
                WindowManager.LayoutParams.FLAG_TURN_SCREEN_ON
        )
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
        alarmChannel = channel

        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getPendingEmergency" -> {
                    val fromIntent = EmergencyAlarmState.extractFromIntent(intent)
                    val fromPrefs = EmergencyAlarmState.getPendingEmergencyMap(this)
                    result.success(fromIntent ?: fromPrefs)
                }
                "stopAlarm" -> {
                    EmergencyAlarmState.clearPendingEmergency(this)
                    startService(EmergencyAlarmService.createStopIntent(this))
                    val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                    nm?.cancel(EmergencyAlarmService.NOTIFICATION_ID)
                    result.success(true)
                }
                "dismissKeyguard" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        val km = getSystemService(Context.KEYGUARD_SERVICE) as? KeyguardManager
                        if (km?.isKeyguardLocked == true) {
                            km.requestDismissKeyguard(this, null)
                        }
                    }
                    result.success(true)
                }
                // Offline demo: the Flutter poller found a new emergency on the local server
                "startNativeAlarm" -> {
                    try {
                        val args = call.arguments as? Map<*, *>
                        val sessionId = args?.get("sessionId")?.toString().orEmpty()
                        val tagGuid = args?.get("tagGuid")?.toString().orEmpty()
                        val latitude = args?.get("latitude")?.toString() ?: "0"
                        val longitude = args?.get("longitude")?.toString() ?: "0"
                        val timestamp = args?.get("timestamp")?.toString().orEmpty()
                        if (sessionId.isEmpty()) {
                            result.success(false)
                        } else {
                            EmergencyAlarmState.savePendingEmergency(
                                context = this,
                                sessionId = sessionId,
                                tagGuid = tagGuid,
                                latitude = latitude,
                                longitude = longitude,
                                timestamp = timestamp
                            )
                            ContextCompat.startForegroundService(
                                this,
                                EmergencyAlarmService.createStartIntent(
                                    context = this,
                                    sessionId = sessionId,
                                    tagGuid = tagGuid,
                                    latitude = latitude,
                                    longitude = longitude,
                                    timestamp = timestamp
                                )
                            )
                            result.success(true)
                        }
                    } catch (e: Exception) {
                        // e.g. Android 12+ blocks starting a foreground service from the background
                        result.success(false)
                    }
                }
                "ensurePermissions" -> {
                    ensureCriticalAlertPermissions()
                    result.success(true)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)

        val emergencyData = EmergencyAlarmState.extractFromIntent(intent)
            ?: EmergencyAlarmState.getPendingEmergencyMap(this)

        if (emergencyData != null) {
            alarmChannel?.invokeMethod("onEmergencyIntent", emergencyData)
        }
    }

    private fun ensureCriticalAlertPermissions() {
        // 1. Android 14+ Full Screen Intent permission check
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            if (nm != null && !nm.canUseFullScreenIntent()) {
                try {
                    val fsiIntent = Intent(
                        Settings.ACTION_MANAGE_APP_USE_FULL_SCREEN_INTENT,
                        Uri.parse("package:$packageName")
                    ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
                    startActivity(fsiIntent)
                    return
                } catch (_: Exception) {
                }
            }
        }

        // 2. Battery Optimization exemption (crucial on Samsung One UI when app is closed)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
            val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
            if (pm != null && !pm.isIgnoringBatteryOptimizations(packageName)) {
                try {
                    val batteryIntent = Intent(
                        Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                        Uri.parse("package:$packageName")
                    ).apply { addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) }
                    startActivity(batteryIntent)
                } catch (_: Exception) {
                }
            }
        }
    }
}
