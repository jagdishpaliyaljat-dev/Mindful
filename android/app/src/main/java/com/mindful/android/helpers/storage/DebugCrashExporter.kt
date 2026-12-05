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

import android.content.ContentValues
import android.content.Context
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.util.Log
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Writes Dart/Flutter error reports to the public Downloads directory.
 *
 * Debug builds of Mindful can fail before the UI is usable, which makes the
 * in-app crash log screen unreachable and hides the stack trace inside the
 * app's private database. Exporting the report through MediaStore makes the
 * full stack readable from outside the app (e.g. via a file manager or shell)
 * without requiring any storage permission on API 29+.
 */
object DebugCrashExporter {
    private const val TAG = "Mindful.DebugCrashExporter"
    private const val MAX_EXPORTS = 10

    private var exportCount = 0

    fun export(context: Context, error: String, stack: String): Boolean {
        if (exportCount >= MAX_EXPORTS) return false

        val name = "mindful-crash-${
            SimpleDateFormat("yyyyMMdd-HHmmss", Locale.US).format(Date())
        }-${System.currentTimeMillis() % 1000}.txt"

        val content = buildString {
            appendLine("Mindful debug crash report")
            appendLine("========================")
            appendLine("Time: ${Date()}")
            appendLine("Package: ${context.packageName}")
            appendLine("Android: ${Build.VERSION.RELEASE} (SDK ${Build.VERSION.SDK_INT})")
            appendLine("Device: ${Build.MANUFACTURER} ${Build.MODEL}")
            appendLine()
            appendLine("Error:")
            appendLine(error)
            appendLine()
            appendLine("Stack trace:")
            appendLine(stack)
        }

        exportCount++
        return try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                exportViaMediaStore(context, name, content)
            } else {
                exportViaFile(name, content)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Failed to export crash report", e)
            false
        }
    }

    private fun exportViaMediaStore(
        context: Context,
        name: String,
        content: String,
    ): Boolean {
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, name)
            put(MediaStore.Downloads.MIME_TYPE, "text/plain")
            put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
            put(MediaStore.Downloads.IS_PENDING, 1)
        }

        val resolver = context.contentResolver
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: return false

        resolver.openOutputStream(uri)?.use { stream ->
            stream.write(content.toByteArray())
        }

        values.clear()
        values.put(MediaStore.Downloads.IS_PENDING, 0)
        resolver.update(uri, values, null, null)
        return true
    }

    @Suppress("DEPRECATION")
    private fun exportViaFile(name: String, content: String): Boolean {
        val dir = Environment.getExternalStoragePublicDirectory(
            Environment.DIRECTORY_DOWNLOADS
        )
        if (!dir.exists() && !dir.mkdirs()) return false

        File(dir, name).writeText(content)
        return true
    }
}
