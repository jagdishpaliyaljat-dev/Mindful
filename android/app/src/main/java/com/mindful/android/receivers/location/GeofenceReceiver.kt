package com.mindful.android.receivers.location

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofencingEvent
import com.mindful.android.helpers.location.LocationLockHelper
import com.mindful.android.helpers.storage.SharedPrefsHelper

/**
 * Entry / exit events for the saved location zones.
 *
 * The device's "inside" zone ids are persisted, then the tracker service is
 * (re)started so it picks the new lock state up from
 * [LocationLockHelper.getActiveLockedApps].
 */
class GeofenceReceiver : BroadcastReceiver() {
    companion object {
        private const val TAG = "Mindful.GeofenceReceiver"
    }

    override fun onReceive(context: Context, intent: Intent) {
        try {
            val event = GeofencingEvent.fromIntent(intent) ?: return
            if (event.hasError()) {
                Log.e(TAG, "onReceive: Geofencing event error ${event.errorCode}")
                return
            }

            val triggeringGeofences = event.triggeringGeofences ?: return
            val insideIds = LocationLockHelper.getInsideZoneIds(context).toMutableSet()

            when (event.geofenceTransition) {
                Geofence.GEOFENCE_TRANSITION_ENTER -> {
                    triggeringGeofences.forEach { insideIds.add(it.requestId) }
                    Log.d(TAG, "onReceive: Entered zones ${triggeringGeofences.map { it.requestId }}")
                }

                Geofence.GEOFENCE_TRANSITION_EXIT -> {
                    triggeringGeofences.forEach { insideIds.remove(it.requestId) }
                    Log.d(TAG, "onReceive: Left zones ${triggeringGeofences.map { it.requestId }}")
                }

                else -> return
            }

            LocationLockHelper.setInsideZoneIds(context, insideIds)
            LocationLockHelper.refreshLock(context)
        } catch (e: Exception) {
            Log.e(TAG, "onReceive: Failed to process geofence transition", e)
            SharedPrefsHelper.insertCrashLogToPrefs(context, e)
        }
    }
}
