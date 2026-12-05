package com.mindful.android.helpers.location

import android.content.Context
import android.content.Intent
import android.location.Location
import android.util.Log
import androidx.core.content.ContextCompat
import com.mindful.android.generics.ServiceBinder
import com.mindful.android.helpers.storage.SharedPrefsHelper
import com.mindful.android.models.LocationZone
import com.mindful.android.services.tracking.MindfulTrackerService
import com.mindful.android.utils.Utils

/**
 * Single source of truth for the location based lock system.
 *
 * The lock is always derived from the saved zones plus the set of zones the
 * device is currently inside of. Nothing else is persisted, so the state can
 * never drift out of sync after a reboot or a service restart.
 */
object LocationLockHelper {
    private const val TAG = "Mindful.LocationLockHelper"

    fun getZones(context: Context): List<LocationZone> =
        LocationZone.listFromJson(SharedPrefsHelper.getSetLocationZones(context, null))

    fun getInsideZoneIds(context: Context): Set<String> =
        SharedPrefsHelper.getSetLocationZonesInside(context, null)

    fun setInsideZoneIds(context: Context, ids: Set<String>) =
        SharedPrefsHelper.getSetLocationZonesInside(context, ids)

    /** Returns [true] when the zone is currently enforcing its lock. */
    fun isZoneActive(zone: LocationZone, insideIds: Set<String>): Boolean {
        if (!zone.enabled) return false
        return if (zone.lockOnEnter) insideIds.contains(zone.id) else !insideIds.contains(zone.id)
    }

    /** Union of all apps that should be paused right now. */
    fun getActiveLockedApps(context: Context): Set<String> {
        val insideIds = getInsideZoneIds(context)
        return getZones(context)
            .filter { isZoneActive(it, insideIds) }
            .flatMap { it.apps }
            .toSet()
    }

    /** Names of the zones that are currently enforcing their lock. */
    fun getActiveZoneNames(context: Context): List<String> {
        val insideIds = getInsideZoneIds(context)
        return getZones(context)
            .filter { isZoneActive(it, insideIds) }
            .map { it.name }
    }

    /**
     * Recomputes the "inside" set from the current GPS fix and then refreshes
     * the lock. Used right after the zones are saved so the new lock applies
     * immediately instead of waiting for the next geofence transition.
     */
    fun refreshInsideStateFromLocation(context: Context) {
        val appContext = context.applicationContext

        if (!GeofenceHelper.hasLocationPermission(appContext)) {
            refreshLock(appContext)
            return
        }

        LocationHelper.getCurrentLocation(appContext) { latitude, longitude ->
            if (latitude != null && longitude != null) {
                val distance = FloatArray(1)
                val insideIds = getZones(appContext)
                    .filter { it.enabled }
                    .filter { zone ->
                        Location.distanceBetween(
                            latitude,
                            longitude,
                            zone.latitude,
                            zone.longitude,
                            distance
                        )
                        distance[0] <= zone.radiusMeters
                    }
                    .map { it.id }
                    .toSet()

                setInsideZoneIds(appContext, insideIds)
            }

            refreshLock(appContext)
        }
    }

    /**
     * Pushes the current location lock state to the tracker service.
     *
     * The tracker reads the state again in [MindfulTrackerService.onStartCommand],
     * so simply (re)starting it is enough — no binding race here.
     */
    fun refreshLock(context: Context) {
        try {
            val lockedApps = getActiveLockedApps(context)
            val serviceRunning = Utils.isServiceRunning(context, MindfulTrackerService::class.java)

            if (lockedApps.isEmpty() && !serviceRunning) {
                Log.d(TAG, "refreshLock: No lock and tracker not running, nothing to do")
                return
            }

            val intent = Intent(context, MindfulTrackerService::class.java)
                .setAction(ServiceBinder.ACTION_START_MINDFUL_SERVICE)
                .putExtra(ServiceBinder.EXTRA_LOCATION_SYNC, true)
            ContextCompat.startForegroundService(context, intent)

            Log.d(
                TAG,
                "refreshLock: Locked apps=${lockedApps.size}, serviceRunning=$serviceRunning"
            )
        } catch (e: Exception) {
            Log.e(TAG, "refreshLock: Failed to refresh location lock", e)
            SharedPrefsHelper.insertCrashLogToPrefs(context, e)
        }
    }
}
