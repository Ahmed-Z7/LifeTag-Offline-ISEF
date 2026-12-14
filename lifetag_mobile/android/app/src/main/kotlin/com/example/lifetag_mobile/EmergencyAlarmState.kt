package com.example.lifetag_mobile

import android.content.Context
import android.content.Intent

object EmergencyAlarmState {
    private const val PREFS_NAME = "lifetag_native_sos"
    private const val KEY_ACTIVE = "is_active"
    private const val KEY_SESSION_ID = "session_id"
    private const val KEY_TAG_GUID = "tag_guid"
    private const val KEY_LAT = "latitude"
    private const val KEY_LNG = "longitude"
    private const val KEY_TIMESTAMP = "timestamp"
    private const val KEY_LAST_HANDLED_ID = "last_handled_session_id"

    const val EXTRA_SOS_EMERGENCY = "sos_emergency"
    const val EXTRA_SESSION_ID = "sessionId"
    const val EXTRA_TAG_GUID = "tagGuid"
    const val EXTRA_LATITUDE = "latitude"
    const val EXTRA_LONGITUDE = "longitude"
    const val EXTRA_TIMESTAMP = "timestamp"

    fun isSessionHandled(context: Context, sessionId: String): Boolean {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val lastHandled = prefs.getString(KEY_LAST_HANDLED_ID, null)
        return lastHandled == sessionId
    }

    fun savePendingEmergency(
        context: Context,
        sessionId: String,
        tagGuid: String,
        latitude: String,
        longitude: String,
        timestamp: String
    ) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_ACTIVE, true)
            .putString(KEY_SESSION_ID, sessionId)
            .putString(KEY_TAG_GUID, tagGuid)
            .putString(KEY_LAT, latitude)
            .putString(KEY_LNG, longitude)
            .putString(KEY_TIMESTAMP, timestamp)
            .putString(KEY_LAST_HANDLED_ID, sessionId)
            .commit()
    }

    fun getPendingEmergencyMap(context: Context): Map<String, String>? {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        if (!prefs.getBoolean(KEY_ACTIVE, false)) return null
        val sessionId = prefs.getString(KEY_SESSION_ID, null) ?: return null
        return mapOf(
            "type" to "emergency",
            "sessionId" to sessionId,
            "tagGuid" to (prefs.getString(KEY_TAG_GUID, "") ?: ""),
            "latitude" to (prefs.getString(KEY_LAT, "0") ?: "0"),
            "longitude" to (prefs.getString(KEY_LNG, "0") ?: "0"),
            "timestamp" to (prefs.getString(KEY_TIMESTAMP, "") ?: "")
        )
    }

    fun extractFromIntent(intent: Intent?): Map<String, String>? {
        if (intent == null || !intent.getBooleanExtra(EXTRA_SOS_EMERGENCY, false)) return null
        val sessionId = intent.getStringExtra(EXTRA_SESSION_ID) ?: return null
        return mapOf(
            "type" to "emergency",
            "sessionId" to sessionId,
            "tagGuid" to (intent.getStringExtra(EXTRA_TAG_GUID) ?: ""),
            "latitude" to (intent.getStringExtra(EXTRA_LATITUDE) ?: "0"),
            "longitude" to (intent.getStringExtra(EXTRA_LONGITUDE) ?: "0"),
            "timestamp" to (intent.getStringExtra(EXTRA_TIMESTAMP) ?: "")
        )
    }

    fun clearPendingEmergency(context: Context) {
        context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            .edit()
            .putBoolean(KEY_ACTIVE, false)
            .remove(KEY_SESSION_ID)
            .remove(KEY_TAG_GUID)
            .remove(KEY_LAT)
            .remove(KEY_LNG)
            .remove(KEY_TIMESTAMP)
            .commit()
    }
}
