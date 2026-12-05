/*
 *
 *  *
 *  *  * Copyright (c) 2024 Mindful (https://github.com/akaMrNagar/Mindful)
 *  *  * Author : Pawan Nagar (https://github.com/akaMrNagar)
 *  *  *
 *  *  * This source code is licensed under the GPL-2.0 license license found in the
 *  *  * LICENSE file in the root directory of this source tree.
 *  *
 *
 */
package com.mindful.android.helpers

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import android.util.Log
import androidx.work.Data
import androidx.work.ExistingPeriodicWorkPolicy
import androidx.work.ExistingWorkPolicy
import androidx.work.OneTimeWorkRequestBuilder
import androidx.work.PeriodicWorkRequestBuilder
import androidx.work.WorkManager
import com.mindful.android.AppConstants
import com.mindful.android.generics.SafeServiceConnection
import com.mindful.android.models.BedtimeSchedule
import com.mindful.android.models.NotificationSettings
import com.mindful.android.receivers.alarm.BedtimeRoutineReceiver
import com.mindful.android.receivers.alarm.BedtimeRoutineReceiver.Companion.EXTRA_BEDTIME_SETTINGS_JSON
import com.mindful.android.receivers.alarm.MidnightResetReceiver
import com.mindful.android.receivers.alarm.MidnightResetReceiver.MidnightResetWorker
import com.mindful.android.receivers.alarm.NotificationBatchReceiver
import com.mindful.android.receivers.alarm.NotificationBatchReceiver.Companion.EXTRA_NOTIFICATION_SETTINGS_JSON
import com.mindful.android.receivers.alarm.NotificationBatchReceiver.NotificationBatchWorker
import com.mindful.android.services.tracking.MindfulTrackerService
import com.mindful.android.utils.DateTimeUtils.todToTodayCal
import com.mindful.android.utils.Utils
import java.util.Calendar
import java.util.Date
import java.util.concurrent.TimeUnit

/**
 * Schedules the time based tasks of the app.
 *
 * Non-critical tasks (midnight reset, notification batching, the bedtime
 * heads-up alert) run through WorkManager so they never need the exact alarm
 * permission and are batched by the OS. Only the bedtime start/stop actions,
 * which enforce the routine, use exact alarms.
 */
object AlarmTasksSchedulingHelper {
    private const val TAG = "Mindful.AlarmTasksSchedulingHelper"
    private const val MIDNIGHT_RESET_ALARM_ID = 101
    private const val BEDTIME_ROUTINE_ALARM_ID = 102
    private const val NOTIFICATION_BATCH_ALARM_ID = 103

    // WorkManager names/tags for the non-critical tasks. These tasks do not
    // need alarm-clock precision, so they run through WorkManager instead of
    // exact alarms. That keeps them working without the exact alarm permission
    // (and without waking the device at a precise moment).
    private const val MIDNIGHT_RESET_WORK_NAME = "Mindful.MidnightReset"
    private const val BEDTIME_ALERT_WORK_NAME = "Mindful.BedtimeAlert"
    private const val BEDTIME_ALERT_WORK_TAG = "Mindful.BedtimeAlert"
    private const val NOTIFICATION_BATCH_WORK_NAME = "Mindful.NotificationBatch"


    /**
     * Schedules the daily midnight reset through WorkManager.
     *
     * Resetting the daily counters does not need second-level precision, so an
     * inexact periodic work is enough and avoids the exact-alarm permission.
     *
     * @param context               The application context.
     * @param checkBeforeScheduling Keep the existing schedule when the app is
     *                              launched normally, realign it on boot.
     */
    fun scheduleMidnightResetTask(context: Context, checkBeforeScheduling: Boolean) {
        val appContext = context.applicationContext

        // Cancel the exact alarm left behind by older versions so the reset
        // cannot run twice during the upgrade.
        cancelExactAlarmTasks(
            context = appContext,
            receiverClass = MidnightResetReceiver::class.java,
            requestCode = MIDNIGHT_RESET_ALARM_ID,
            intentActions = listOf(MidnightResetReceiver.ACTION_START_MIDNIGHT_RESET),
        )

        val cal = Calendar.getInstance()
        cal[Calendar.HOUR_OF_DAY] = 0
        cal[Calendar.MINUTE] = 0
        cal[Calendar.SECOND] = 3 // For safe side
        cal[Calendar.MILLISECOND] = 0
        cal.add(Calendar.DATE, 1)

        val delayMs = (cal.timeInMillis - System.currentTimeMillis()).coerceAtLeast(0L)

        val request = PeriodicWorkRequestBuilder<MidnightResetWorker>(24, TimeUnit.HOURS)
            .setInitialDelay(delayMs, TimeUnit.MILLISECONDS)
            .addTag(MIDNIGHT_RESET_WORK_NAME)
            .build()

        WorkManager.getInstance(appContext).enqueueUniquePeriodicWork(
            MIDNIGHT_RESET_WORK_NAME,
            if (checkBeforeScheduling) ExistingPeriodicWorkPolicy.KEEP
            else ExistingPeriodicWorkPolicy.CANCEL_AND_REENQUEUE,
            request,
        )
        Log.d(TAG, "scheduleMidnightResetTask: Midnight reset work scheduled in ${delayMs}ms")
    }

    /**
     * Schedules the bedtime alert, start, and stop tasks based on the bedtime settings.
     *
     * @param context         The application context.
     * @param jsonBedtimeSettings The json string representation of Bedtime settings object used for scheduling.
     */
    fun scheduleBedtimeRoutineTasks(context: Context, jsonBedtimeSettings: String) {
        val bedtimeSchedule = BedtimeSchedule.fromJson(jsonBedtimeSettings)
        val extraMap = mapOf(
            EXTRA_BEDTIME_SETTINGS_JSON to jsonBedtimeSettings
        )

        val nowInMs = System.currentTimeMillis()
        var alertTimeMs = todToTodayCal(bedtimeSchedule.scheduleStartTime - 30).timeInMillis
        var startTimeMs = todToTodayCal(bedtimeSchedule.scheduleStartTime).timeInMillis
        var endTimeMs =
            todToTodayCal(bedtimeSchedule.scheduleStartTime + bedtimeSchedule.scheduleDurationInMins).timeInMillis

        // Bedtime is already ended then reschedule for the next day
        if (endTimeMs < nowInMs) {
            alertTimeMs += AppConstants.ONE_DAY_IN_MS
            startTimeMs += AppConstants.ONE_DAY_IN_MS
            endTimeMs += AppConstants.ONE_DAY_IN_MS
        }

        // The heads-up notification is not time critical, so it runs through
        // WorkManager. Bedtime start/stop below stay as exact alarms because
        // they enforce the routine and a 15 minute delay would be noticeable.
        cancelExactAlarmTasks(
            context = context.applicationContext,
            receiverClass = BedtimeRoutineReceiver::class.java,
            requestCode = BEDTIME_ROUTINE_ALARM_ID,
            intentActions = listOf(BedtimeRoutineReceiver.ACTION_ALERT_BEDTIME),
        )
        if (alertTimeMs > nowInMs) {
            scheduleBedtimeAlertWork(context, jsonBedtimeSettings, alertTimeMs)
        } else {
            WorkManager.getInstance(context.applicationContext)
                .cancelAllWorkByTag(BEDTIME_ALERT_WORK_TAG)
        }

        // Bedtime start and stop tasks
        scheduleOrUpdateExactAlarmTask(
            context = context,
            receiverClass = BedtimeRoutineReceiver::class.java,
            intentAction = BedtimeRoutineReceiver.ACTION_START_BEDTIME,
            epochTimeMs = startTimeMs,
            requestCode = BEDTIME_ROUTINE_ALARM_ID,
            extraMap = extraMap,
        )
        scheduleOrUpdateExactAlarmTask(
            context = context,
            receiverClass = BedtimeRoutineReceiver::class.java,
            intentAction = BedtimeRoutineReceiver.ACTION_STOP_BEDTIME,
            epochTimeMs = endTimeMs,
            requestCode = BEDTIME_ROUTINE_ALARM_ID,
            extraMap = extraMap,
        )
        Log.d(
            TAG, """
                 scheduleBedtimeStartTask: Bedtime routine tasks scheduled successfully for - 
                 alert: ${if (alertTimeMs > nowInMs) "" else "(skipping) "}${Date(alertTimeMs)}
                 start: ${Date(startTimeMs)}
                 end: ${Date(endTimeMs)}
                 """.trimIndent()
        )
    }

    private fun scheduleBedtimeAlertWork(
        context: Context,
        jsonBedtimeSettings: String,
        epochTimeMs: Long,
    ) {
        val delayMs = (epochTimeMs - System.currentTimeMillis()).coerceAtLeast(0L)
        val request = OneTimeWorkRequestBuilder<BedtimeRoutineReceiver.BedtimeRoutineWorker>()
            .setInitialDelay(delayMs, TimeUnit.MILLISECONDS)
            .addTag(BEDTIME_ALERT_WORK_TAG)
            .setInputData(
                Data.Builder()
                    .putString("action", BedtimeRoutineReceiver.ACTION_ALERT_BEDTIME)
                    .putString(EXTRA_BEDTIME_SETTINGS_JSON, jsonBedtimeSettings)
                    .build()
            )
            .build()

        WorkManager.getInstance(context.applicationContext).enqueueUniqueWork(
            BEDTIME_ALERT_WORK_NAME,
            ExistingWorkPolicy.REPLACE,
            request,
        )
        Log.d(TAG, "scheduleBedtimeAlertWork: Bedtime alert work scheduled in ${delayMs}ms")
    }


    /**
     * Cancels both scheduled start and stop bedtime routine tasks.
     *
     * @param context The application context.
     */
    fun cancelBedtimeRoutineTasks(context: Context) {
        // Cancel the exact start/stop alarms
        cancelExactAlarmTasks(
            context = context,
            receiverClass = BedtimeRoutineReceiver::class.java,
            requestCode = BEDTIME_ROUTINE_ALARM_ID,
            intentActions = listOf(
                BedtimeRoutineReceiver.ACTION_ALERT_BEDTIME,
                BedtimeRoutineReceiver.ACTION_START_BEDTIME,
                BedtimeRoutineReceiver.ACTION_STOP_BEDTIME
            ),
        )

        // Cancel the WorkManager driven alert
        WorkManager.getInstance(context.applicationContext)
            .cancelAllWorkByTag(BEDTIME_ALERT_WORK_TAG)

        // Let service know
        runCatching {
            if (Utils.isServiceRunning(context, MindfulTrackerService::class.java)) {
                val conn = SafeServiceConnection(context, MindfulTrackerService::class.java)
                conn.setOnConnectedCallback { service ->
                    service.getRestrictionManager.updateBedtimeApps(
                        null
                    )
                }
                conn.bindService()
                conn.unBindService()
            }
        }
        Log.d(TAG, "cancelBedtimeRoutineTasks: Bedtime routine tasks cancelled successfully")
    }

    /**
     * Schedules next future possible notification batch.
     *
     * @param context      The application context.
     * @param jsonNotificationSettings The json of Notification Settings.
     */
    fun scheduleNotificationBatchTask(context: Context, jsonNotificationSettings: String) {
        val appContext = context.applicationContext
        val settings = NotificationSettings.fromJson(jsonNotificationSettings)
        if (settings.schedules.isEmpty()) {
            cancelNotificationBatchTask(appContext)
            return
        }

        // Remove any exact alarm left behind by older versions.
        cancelExactAlarmTasks(
            context = appContext,
            receiverClass = NotificationBatchReceiver::class.java,
            requestCode = NOTIFICATION_BATCH_ALARM_ID,
            intentActions = listOf(NotificationBatchReceiver.ACTION_PUSH_BATCH),
        )

        val now = System.currentTimeMillis()
        var nextAlarmTimeMs: Long? = null

        // Find the first future TOD
        for (schedule in settings.schedules) {
            val currentTime = todToTodayCal(schedule.todMinutes).timeInMillis
            if (currentTime > now) {
                nextAlarmTimeMs = currentTime
                break
            }
        }

        // If no future TOD, schedule for the first TOD of the next day
        val nextTimeMs = nextAlarmTimeMs
            ?: (todToTodayCal(settings.schedules[0].todMinutes).timeInMillis + AppConstants.ONE_DAY_IN_MS)

        val delayMs = (nextTimeMs - System.currentTimeMillis()).coerceAtLeast(0L)
        val request = OneTimeWorkRequestBuilder<NotificationBatchWorker>()
            .setInitialDelay(delayMs, TimeUnit.MILLISECONDS)
            .setInputData(
                Data.Builder()
                    .putString(EXTRA_NOTIFICATION_SETTINGS_JSON, jsonNotificationSettings)
                    .build()
            )
            .build()

        // REPLACE drops any batch left over from an older schedule. Calling it
        // from the worker is safe: WorkManager cancels the running spec first
        // and only then inserts the next one.
        WorkManager.getInstance(appContext).enqueueUniqueWork(
            NOTIFICATION_BATCH_WORK_NAME,
            ExistingWorkPolicy.REPLACE,
            request,
        )
        Log.d(
            TAG,
            "scheduleNotificationBatchTask: Notification batch work scheduled in ${delayMs}ms"
        )
    }

    /**
     * Cancels notification batch schedule task.
     *
     * @param context The application context.
     */
    fun cancelNotificationBatchTask(context: Context) {
        val appContext = context.applicationContext
        WorkManager.getInstance(appContext).cancelUniqueWork(NOTIFICATION_BATCH_WORK_NAME)

        cancelExactAlarmTasks(
            context = appContext,
            receiverClass = NotificationBatchReceiver::class.java,
            requestCode = NOTIFICATION_BATCH_ALARM_ID,
            intentActions = listOf(NotificationBatchReceiver.ACTION_PUSH_BATCH)
        )
        Log.d(TAG, "cancelNotificationBatchTask: Notification batch tasks cancelled successfully")
    }

    /**
     * Schedules or updates an alarm task with the specified parameters.
     *
     * @param context       The application context.
     * @param receiverClass The receiver class for the alarm.
     * @param intentAction  The action to be set on the intent.
     * @param requestCode   A unique identifier for this alarm, used to update or cancel it later.
     * @param epochTimeMs   The time at which the alarm should go off, in milliseconds since epoch.
     * @param extraMap         An optional map of key-value pairs to be passed as extras in the `Intent`. Value should be serialized json.  Default is `null`.
     */
    private fun scheduleOrUpdateExactAlarmTask(
        context: Context,
        receiverClass: Class<*>,
        intentAction: String,
        requestCode: Int,
        epochTimeMs: Long,
        extraMap: Map<String, String>? = null,
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context.applicationContext, receiverClass).setAction(intentAction)
        extraMap?.let {
            it.forEach { entry ->
                intent.putExtra(entry.key, entry.value)
            }
        }

        val pendingIntent = PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S && !alarmManager.canScheduleExactAlarms()) {
            // Without the exact-alarm permission setExactAndAllowWhileIdle()
            // throws, which used to silently skip bedtime start/stop entirely.
            // An inexact idle-aware alarm still keeps the routine working.
            Log.w(
                TAG,
                "scheduleOrUpdateExactAlarmTask: Exact alarm permission missing, scheduling inexact"
            )
            alarmManager.setAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                epochTimeMs,
                pendingIntent
            )
        } else {
            alarmManager.setExactAndAllowWhileIdle(
                AlarmManager.RTC_WAKEUP,
                epochTimeMs,
                pendingIntent
            )
        }
    }

    /**
     * Cancels all the exact alarm task related to the service class and the list of actions.
     *
     * @param context       The application context.
     * @param receiverClass The receiver class for the alarm.
     * @param intentActions The list of actions to be set on the intents.
     */
    private fun cancelExactAlarmTasks(
        context: Context,
        receiverClass: Class<*>,
        requestCode: Int,
        intentActions: List<String>,
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager

        for (action in intentActions) {
            val intent = Intent(context.applicationContext, receiverClass).setAction(action)
            // FLAG_NO_CREATE returns null when this version never scheduled the
            // alarm, so no orphan PendingIntent is created just to cancel it.
            val pendingIntent = PendingIntent.getBroadcast(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_NO_CREATE or PendingIntent.FLAG_IMMUTABLE
            )
            pendingIntent?.let { alarmManager.cancel(it) }
        }
    }
}
