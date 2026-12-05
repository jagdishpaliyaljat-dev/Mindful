package com.mindful.android.services.tracking

import android.app.Service.USAGE_STATS_SERVICE
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.util.Log
import androidx.annotation.WorkerThread
import com.mindful.android.receivers.AccessibilityReceiver
import com.mindful.android.receivers.DeviceLockUnlockReceiver
import com.mindful.android.services.accessibility.MindfulAccessibilityService
import com.mindful.android.utils.Utils
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledExecutorService
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit


class LaunchTrackingManager(
    private val context: Context,
    private val onNewAppLaunched: (packageName: String) -> Unit,
    private val dismissOverlay: () -> Unit,
    private val cancelReminders: () -> Unit,
) {
    companion object {
        private const val TAG = "Mindful.LaunchTrackingManager"

        /**
         * Accessibility events (TrackingManager -> ACTION_NEW_APP_LAUNCHED) are the
         * primary source for app launches. Polling is only used when the
         * accessibility service is unavailable, so a slower interval is enough and
         * saves a lot of battery compared to the old 750 ms poll.
         */
        private const val FALLBACK_POLL_INTERVAL_MS: Long = 2000L

        /** Lookback used to find the app that is currently in the foreground. */
        private const val ACTIVE_APP_LOOKBACK_MS: Long = 6 * 60 * 60 * 1000L
    }

    private val executorService: ScheduledExecutorService = Executors.newScheduledThreadPool(2)
    private val lockUnlockReceiver = DeviceLockUnlockReceiver { isUnlocked ->
        if (isUnlocked) onDeviceUnlocked() else onDeviceLocked()
    }
    private val accessibilityReceiver = AccessibilityReceiver(
        onNewAppLaunched = { executorService.submit { invokeNewAppLaunched(it) } },
        onServiceStatusChanged = { isActive ->
            isManualTrackingOn = !isActive
            if (isActive) onDeviceLocked() else onDeviceUnlocked()
        },
    )

    private var periodicTaskHandle: ScheduledFuture<*>? = null
    private var usageStatsManager: UsageStatsManager? = null
    private var isManualTrackingOn: Boolean = true
    private var isTrackingPaused: Boolean = false

    private var lastUsageQueryTimestamp = System.currentTimeMillis()
    private var lastLaunchedApp = ""
    private val activeApps = LinkedHashSet<String>()

    init {
        // Register receivers
        lockUnlockReceiver.register(context)
        accessibilityReceiver.register(context)

        // Start tracking
        onDeviceUnlocked()
    }


    @WorkerThread
    private fun onDeviceUnlocked() {
        // Check if accessibility is already running
        isManualTrackingOn =
            !Utils.isServiceRunning(context, MindfulAccessibilityService::class.java)

        // Start tracking manually only if accessibility is not running.
        // When accessibility is active, TYPE_WINDOW_STATE_CHANGED events are the
        // primary (and battery-free) way of detecting app launches.
        if (isManualTrackingOn) {
            // First cancel earlier task if already not cancelled
            periodicTaskHandle?.cancel(true)

            // Schedule new fallback task
            periodicTaskHandle = executorService.scheduleWithFixedDelay(
                { findLaunchedApp() },
                0L,
                FALLBACK_POLL_INTERVAL_MS,
                TimeUnit.MILLISECONDS
            )
        }

        Log.d(
            TAG,
            "onDeviceUnlocked: Usage tracking started " +
                    "(manualFallback=$isManualTrackingOn, interval=${FALLBACK_POLL_INTERVAL_MS}ms)"
        )
        executorService.submit { invokeNewAppLaunched(lastLaunchedApp) }
    }

    @WorkerThread
    private fun onDeviceLocked() {
        periodicTaskHandle?.cancel(true)
        periodicTaskHandle = null

        // Cancel reminders and remove overlay
        cancelReminders.invoke()
        dismissOverlay.invoke()
        Log.d(TAG, "onDeviceLocked: Usage tracking stopped")
    }

    /**
     * Detect if any app is opened using usage states.
     * @param msInPastFromLastCheck  past millis from the last check
     */
    @Synchronized
    @WorkerThread
    private fun findLaunchedApp(msInPastFromLastCheck: Long = 0L) {
        // Initialize usage states manager
        if (usageStatsManager == null) {
            usageStatsManager =
                context.getSystemService(USAGE_STATS_SERVICE) as UsageStatsManager
        }

        val timeNow = System.currentTimeMillis()
        val start = lastUsageQueryTimestamp - msInPastFromLastCheck
        lastUsageQueryTimestamp = timeNow

        val usageEvents = usageStatsManager?.queryEvents(start, timeNow)
        usageEvents?.let {
            val currentEvent = UsageEvents.Event()

            while (it.hasNextEvent()) {
                it.getNextEvent(currentEvent)

                val packageName = currentEvent.packageName ?: continue
                when (currentEvent.eventType) {
                    UsageEvents.Event.ACTIVITY_RESUMED -> {
                        // Keep the set ordered by most recently resumed app
                        activeApps.remove(packageName)
                        activeApps.add(packageName)
                    }

                    UsageEvents.Event.ACTIVITY_PAUSED,
                    UsageEvents.Event.ACTIVITY_STOPPED,
                        -> activeApps.remove(packageName)

                    else -> {}
                }
            }
        }

        // Most recently resumed app is the one currently in the foreground
        val currentApp = activeApps.lastOrNull()
        if (currentApp != null && currentApp != lastLaunchedApp) {
            invokeNewAppLaunched(currentApp)
        }

        Log.d(TAG, "findLaunchedApp: Opened app: $lastLaunchedApp Active apps: $activeApps ")
    }

    /**
     * Check and Invoke method when new app is launched and tracking is not paused.
     */
    private fun invokeNewAppLaunched(packageName: String) {
        lastLaunchedApp = packageName
        if (isTrackingPaused || packageName.isEmpty()) return

        onNewAppLaunched.invoke(packageName)
    }

    fun reInvokeLastLaunchEvent() = invokeNewAppLaunched(lastLaunchedApp)

    /**
     * Pauses or resumes app launch tracking.
     *
     * @param shouldPause True to pause tracking, false to resume.
     */
    fun pauseResumeTracking(shouldPause: Boolean) {
        isTrackingPaused = shouldPause
        if (!shouldPause) invokeNewAppLaunched(lastLaunchedApp)
    }

    /**
     * Detect if any app is opened in last 6 hours and it is still active.
     * Show overlay if that app is marked as distracting bedtime app.
     */
    fun detectActiveAppForBedtime() {
        findLaunchedApp(ACTIVE_APP_LOOKBACK_MS)
    }

    fun dispose() {
        // Un-Register receivers
        lockUnlockReceiver.unRegister(context)
        accessibilityReceiver.unRegister(context)

        periodicTaskHandle?.cancel(true)
        executorService.shutdownNow()

        onDeviceLocked()
    }
}