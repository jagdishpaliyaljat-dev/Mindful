package com.mindful.android.helpers.location

import android.Manifest
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.util.Log
import androidx.core.content.ContextCompat
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofencingClient
import com.google.android.gms.location.GeofencingRequest
import com.google.android.gms.location.LocationServices
import com.mindful.android.helpers.storage.SharedPrefsHelper
import com.mindful.android.models.LocationZone
import com.mindful.android.receivers.location.GeofenceReceiver

/**
 * Registers / removes the Android geofences for every enabled [LocationZone].
 */
object GeofenceHelper {
    private const val TAG = "Mindful.GeofenceHelper"
    private const val PENDING_INTENT_REQUEST_CODE = 12005

    fun hasLocationPermission(context: Context): Boolean =
        ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED

    fun hasBackgroundLocationPermission(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return true
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.ACCESS_BACKGROUND_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun geofencePendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, GeofenceReceiver::class.java)
        var flags = PendingIntent.FLAG_UPDATE_CURRENT
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            flags = flags or PendingIntent.FLAG_MUTABLE
        }
        return PendingIntent.getBroadcast(
            context,
            PENDING_INTENT_REQUEST_CODE,
            intent,
            flags
        )
    }

    private fun geofencingClient(context: Context): GeofencingClient =
        LocationServices.getGeofencingClient(context.applicationContext)

    /**
     * Removes every previously registered geofence and registers the ones for
     * the currently enabled zones. Safe to call repeatedly.
     */
    fun syncGeofences(context: Context) {
        val appContext = context.applicationContext
        if (!hasLocationPermission(appContext)) {
            Log.d(TAG, "syncGeofences: Location permission is missing")
            return
        }

        val client = geofencingClient(appContext)
        val zones = LocationLockHelper.getZones(appContext).filter { it.enabled }

        try {
            // Wait for the removal to finish, otherwise the add can race with it
            client.removeGeofences(geofencePendingIntent(appContext))
                .addOnCompleteListener {
                    if (zones.isEmpty()) {
                        Log.d(TAG, "syncGeofences: No enabled zones")
                    } else {
                        registerGeofences(appContext, client, zones)
                    }
                }
        } catch (e: Exception) {
            Log.e(TAG, "syncGeofences: Failed to remove old geofences", e)
            if (zones.isNotEmpty()) registerGeofences(appContext, client, zones)
        }
    }

    private fun registerGeofences(
        context: Context,
        client: GeofencingClient,
        zones: List<LocationZone>,
    ) {
        try {
            val geofences = zones.map { zone ->
                Geofence.Builder()
                    .setRequestId(zone.id)
                    .setCircularRegion(
                        zone.latitude,
                        zone.longitude,
                        zone.radiusMeters.coerceIn(100f, 5000f)
                    )
                    .setExpirationDuration(Geofence.NEVER_EXPIRE)
                    .setTransitionTypes(
                        Geofence.GEOFENCE_TRANSITION_ENTER or
                                Geofence.GEOFENCE_TRANSITION_EXIT
                    )
                    .build()
            }

            val request = GeofencingRequest.Builder()
                .setInitialTrigger(GeofencingRequest.INITIAL_TRIGGER_ENTER)
                .addGeofences(geofences)
                .build()

            client.addGeofences(request, geofencePendingIntent(context))
                .addOnSuccessListener {
                    Log.d(TAG, "registerGeofences: Registered ${geofences.size} geofence(s)")
                }
                .addOnFailureListener { e ->
                    Log.e(TAG, "registerGeofences: Failed to register geofences", e)
                    SharedPrefsHelper.insertCrashLogToPrefs(context, e)
                }
        } catch (e: SecurityException) {
            Log.e(TAG, "registerGeofences: Missing location permission", e)
        } catch (e: Exception) {
            Log.e(TAG, "registerGeofences: Failed to build geofences", e)
            SharedPrefsHelper.insertCrashLogToPrefs(context, e)
        }
    }

    /** Called when the last zone is removed or location lock is turned off. */
    fun removeAllGeofences(context: Context) {
        try {
            geofencingClient(context)
                .removeGeofences(geofencePendingIntent(context.applicationContext))
        } catch (e: Exception) {
            Log.e(TAG, "removeAllGeofences: Failed to remove geofences", e)
        }
    }
}
