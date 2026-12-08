/*
 *
 *  * Copyright (c) 2024 Mindful (https://github.com/akaMrNagar/Mindful)
 *  * Author : Pawan Nagar (https://github.com/akaMrNagar)
 *  *
 *  * This source code is licensed under the GPL-2.0 license license found in the
 *  * LICENSE file in the root directory of this source tree.
 *
 */
package com.mindful.android.helpers.storage

import android.content.Context
import android.os.Handler
import android.os.Looper
import android.util.Log
import java.util.concurrent.CountDownLatch
import java.util.concurrent.TimeUnit

/**
 * Detects a blocked Android main thread and writes its stack trace to
 * `mindful-hang-stack.txt` in Downloads.
 *
 * When the UI freezes there is usually no exception to log: the app is simply
 * stuck, so this watchdog pings the main thread from a background thread and
 * records where it was when it stopped answering.
 */
object DebugHangWatchdog {
    private const val TAG = "Mindful.HangWatchdog"

    /// How long the main thread may take to answer a trivial ping.
    private const val PING_TIMEOUT_MS = 6000L

    /// Pause between pings while the app is in the foreground.
    private const val IDLE_DELAY_MS = 4000L

    @Volatile
    private var isForeground = false

    private var appContext: Context? = null
    private var worker: Thread? = null

    fun start(context: Context) {
        if (worker != null) return
        appContext = context.applicationContext

        worker = Thread {
            val handler = Handler(Looper.getMainLooper())
            val mainThread = Looper.getMainLooper().thread

            while (worker != null) {
                try {
                    if (!isForeground) {
                        Thread.sleep(500)
                        continue
                    }

                    val answered = CountDownLatch(1)
                    handler.post { answered.countDown() }

                    if (!answered.await(PING_TIMEOUT_MS, TimeUnit.MILLISECONDS)) {
                        val report = buildString {
                            appendLine("=== MAIN THREAD BLOCKED ===")
                            appendLine("Thread: ${mainThread.name} (state ${mainThread.state})")
                            mainThread.stackTrace.forEach { appendLine("\tat $it") }
                            appendLine()
                        }
                        DebugTrace.append(
                            appContext!!,
                            "mindful-hang-stack.txt",
                            report,
                        )
                        Thread.sleep(30000)
                    } else {
                        Thread.sleep(IDLE_DELAY_MS)
                    }
                } catch (e: InterruptedException) {
                    break
                } catch (e: Exception) {
                    Log.e(TAG, "watchdog loop failed", e)
                    Thread.sleep(IDLE_DELAY_MS)
                }
            }
        }.apply {
            name = "Mindful-HangWatchdog"
            isDaemon = true
            start()
        }
    }

    fun setForeground(value: Boolean) {
        isForeground = value
    }
}
