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
package com.mindful.android.helpers.storage

import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Process
import android.provider.MediaStore
import android.util.Log
import java.io.File
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Appends startup milestones to a text file in the public Downloads directory.
 *
 * Debug builds can fail (or hang) before Flutter renders its first frame, which
 * makes both the in-app crash log screen and the Dart error handler useless.
 * Writing from the native side, starting in [android.app.Activity.onCreate],
 * shows exactly how far startup got and which native call was the last one.
 */
object DebugStartupTrace {
    private const val TAG = "Mindful.StartupTrace"
    private const val DISPLAY_NAME = "mindful-startup-trace.txt"
    private const val MAX_LINES_PER_PROCESS = 600

    private val startMs = System.currentTimeMillis()
    private var linesWritten = 0
    private var cachedUri: Uri? = null

    @Synchronized
    fun mark(context: Context, stage: String) {
        if (linesWritten >= MAX_LINES_PER_PROCESS) return

        val elapsed = System.currentTimeMillis() - startMs
        val time = SimpleDateFormat("HH:mm:ss.SSS", Locale.US).format(Date())
        write(context, "$time (+${elapsed}ms) pid=${Process.myPid()} $stage\n")
    }

    @Synchronized
    fun markError(context: Context, error: Throwable) {
        val elapsed = System.currentTimeMillis() - startMs
        write(
            context,
            "!!! UNCAUGHT at +${elapsed}ms pid=${Process.myPid()}\n" +
                    Log.getStackTraceString(error) + "\n",
        )
    }

    private fun write(context: Context, text: String) {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val resolver = context.contentResolver
                var uri = cachedUri ?: find(context)
                if (uri == null) {
                    uri = insert(context)
                }
                if (uri == null) return

                cachedUri = uri
                resolver.openOutputStream(uri, "wa")?.use { it.write(text.toByteArray()) }
            } else {
                val dir = Environment.getExternalStoragePublicDirectory(
                    Environment.DIRECTORY_DOWNLOADS
                )
                if (!dir.exists() && !dir.mkdirs()) return
                FileOutputStream(File(dir, DISPLAY_NAME), true).use {
                    it.write(text.toByteArray())
                }
            }
            linesWritten++
        } catch (e: Exception) {
            Log.e(TAG, "Failed to append startup trace", e)
        }
    }

    private fun find(context: Context): Uri? {
        val projection = arrayOf(MediaStore.MediaColumns._ID)
        val selection = "${MediaStore.MediaColumns.DISPLAY_NAME} = ?"
        val args = arrayOf(DISPLAY_NAME)

        context.contentResolver.query(
            MediaStore.Downloads.EXTERNAL_CONTENT_URI,
            projection,
            selection,
            args,
            "${MediaStore.MediaColumns.DATE_ADDED} DESC",
        )?.use { cursor ->
            if (cursor.moveToFirst()) {
                return ContentUris.withAppendedId(
                    MediaStore.Downloads.EXTERNAL_CONTENT_URI,
                    cursor.getLong(0),
                )
            }
        }
        return null
    }

    private fun insert(context: Context): Uri? {
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, DISPLAY_NAME)
            put(MediaStore.Downloads.MIME_TYPE, "text/plain")
            put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
            put(MediaStore.Downloads.IS_PENDING, 0)
        }
        return context.contentResolver.insert(
            MediaStore.Downloads.EXTERNAL_CONTENT_URI,
            values,
        )
    }
}
