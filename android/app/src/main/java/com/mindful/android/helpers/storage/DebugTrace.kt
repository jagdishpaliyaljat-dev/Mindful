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

import android.content.ContentUris
import android.content.ContentValues
import android.content.Context
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.util.Log
import java.io.File
import java.io.FileOutputStream
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Appends diagnostic text to a file in the public Downloads directory.
 *
 * Used only by the in-app diagnostics: Android does not allow reading another
 * app's private files without root, and logcat is not available from the
 * sandbox, so Downloads is the one place a crash or hang report can be read.
 */
object DebugTrace {
    private const val TAG = "Mindful.DebugTrace"
    private const val MAX_LINES = 4000

    private val lock = Any()
    private val linesByFile = HashMap<String, Int>()
    private val uriByFile = HashMap<String, Uri>()

    fun append(context: Context, fileName: String, text: String) {
        synchronized(lock) {
            val written = linesByFile[fileName] ?: 0
            if (written >= MAX_LINES) return

            try {
                val time = SimpleDateFormat("HH:mm:ss.SSS", Locale.US).format(Date())
                val stamped = text.split('\n').joinToString("\n") {
                    if (it.isEmpty()) it else "$time $it"
                }

                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                    val uri = uriByFile[fileName] ?: find(context, fileName)?.also {
                        uriByFile[fileName] = it
                    } ?: insert(context, fileName)?.also {
                        uriByFile[fileName] = it
                    }

                    if (uri == null) return

                    context.contentResolver.openOutputStream(uri, "wa")?.use {
                        it.write(stamped.toByteArray())
                    }
                } else {
                    val dir = Environment.getExternalStoragePublicDirectory(
                        Environment.DIRECTORY_DOWNLOADS
                    )
                    if (!dir.exists() && !dir.mkdirs()) return
                    FileOutputStream(File(dir, fileName), true).use {
                        it.write(stamped.toByteArray())
                    }
                }

                linesByFile[fileName] = written + text.count { it == '\n' }.coerceAtLeast(1)
            } catch (e: Exception) {
                Log.e(TAG, "Failed to append to $fileName", e)
            }
        }
    }

    private fun find(context: Context, fileName: String): Uri? {
        val projection = arrayOf(MediaStore.MediaColumns._ID)
        val selection = "${MediaStore.MediaColumns.DISPLAY_NAME} = ?"
        val args = arrayOf(fileName)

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

    private fun insert(context: Context, fileName: String): Uri? {
        val values = ContentValues().apply {
            put(MediaStore.Downloads.DISPLAY_NAME, fileName)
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
