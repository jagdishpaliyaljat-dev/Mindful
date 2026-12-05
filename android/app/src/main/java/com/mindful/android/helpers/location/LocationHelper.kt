package com.mindful.android.helpers.location

import android.annotation.SuppressLint
import android.content.Context
import android.location.Location
import android.util.Log
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import com.google.android.gms.tasks.CancellationTokenSource

/**
 * Small wrapper around the fused location provider used by the zone editor to
 * capture the coordinates of a new saved place.
 */
object LocationHelper {
    private const val TAG = "Mindful.LocationHelper"

    @SuppressLint("MissingPermission")
    fun getCurrentLocation(
        context: Context,
        onResult: (latitude: Double?, longitude: Double?) -> Unit,
    ) {
        if (!GeofenceHelper.hasLocationPermission(context)) {
            onResult(null, null)
            return
        }

        val client = LocationServices.getFusedLocationProviderClient(context.applicationContext)
        val token = CancellationTokenSource().token
        var alreadyReturned = false

        fun deliver(location: Location?) {
            if (alreadyReturned) return
            alreadyReturned = true
            onResult(location?.latitude, location?.longitude)
        }

        fun fallbackToLastKnown() {
            try {
                client.lastLocation
                    .addOnSuccessListener { deliver(it) }
                    .addOnFailureListener { deliver(null) }
            } catch (e: Exception) {
                Log.e(TAG, "getCurrentLocation: lastLocation failed", e)
                deliver(null)
            }
        }

        try {
            client.getCurrentLocation(Priority.PRIORITY_BALANCED_POWER_ACCURACY, token)
                .addOnSuccessListener { location ->
                    if (location != null) deliver(location) else fallbackToLastKnown()
                }
                .addOnFailureListener { e ->
                    Log.e(TAG, "getCurrentLocation: Failed", e)
                    fallbackToLastKnown()
                }
        } catch (e: SecurityException) {
            Log.e(TAG, "getCurrentLocation: Missing permission", e)
            deliver(null)
        } catch (e: Exception) {
            Log.e(TAG, "getCurrentLocation: Unexpected failure", e)
            deliver(null)
        }
    }
}
