package com.example.lifetag_mobile

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class EmergencyActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action == ACTION_SILENCE) {
            EmergencyAlarmState.clearPendingEmergency(context)
            context.startService(EmergencyAlarmService.createStopIntent(context))
        }
    }

    companion object {
        const val ACTION_SILENCE = "com.example.lifetag_mobile.ACTION_SILENCE_SOS"
    }
}
