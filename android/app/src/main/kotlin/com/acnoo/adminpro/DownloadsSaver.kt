package com.acnoo.adminpro

import android.content.ContentValues
import android.content.Context
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import android.webkit.MimeTypeMap
import java.io.File
import java.io.IOException

/**
 * ذخیره در پوشهٔ عمومی Downloads/Jana تا در Files / Downloads دیده شود.
 * Android 10+: MediaStore (بدون WRITE_EXTERNAL_STORAGE).
 * قدیمی‌تر: نوشتن مستقیم + اسکن مدیا.
 */
object DownloadsSaver {
    const val APP_DOWNLOAD_FOLDER = "BaharnakoPlus"

    fun saveFromPath(
        context: Context,
        sourcePath: String,
        filename: String,
        mimeType: String?,
        subdir: String = APP_DOWNLOAD_FOLDER,
    ): String {
        val safeName = sanitizeFilename(filename)
        val mime = mimeType?.takeIf { it.isNotBlank() } ?: guessMime(safeName)
        val source = File(sourcePath)
        if (!source.exists() || !source.isFile) {
            throw IOException("Source file missing: $sourcePath")
        }

        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            saveViaMediaStore(context, source, safeName, mime, subdir)
        } else {
            saveLegacy(context, source, safeName, mime, subdir)
        }
    }

    private fun saveViaMediaStore(
        context: Context,
        source: File,
        filename: String,
        mime: String,
        subdir: String,
    ): String {
        val relativePath = "${Environment.DIRECTORY_DOWNLOADS}/$subdir"
        val resolver = context.contentResolver
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, filename)
            put(MediaStore.MediaColumns.MIME_TYPE, mime)
            put(MediaStore.MediaColumns.RELATIVE_PATH, relativePath)
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
            ?: throw IOException("MediaStore insert failed")
        try {
            resolver.openOutputStream(uri)?.use { out ->
                source.inputStream().use { input -> input.copyTo(out) }
            } ?: throw IOException("Cannot open MediaStore output stream")
            values.clear()
            values.put(MediaStore.MediaColumns.IS_PENDING, 0)
            resolver.update(uri, values, null, null)
        } catch (e: Exception) {
            resolver.delete(uri, null, null)
            throw e
        }
        return "$relativePath/$filename"
    }

    @Suppress("DEPRECATION")
    private fun saveLegacy(
        context: Context,
        source: File,
        filename: String,
        mime: String,
        subdir: String,
    ): String {
        val base = Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_DOWNLOADS)
        val dir = File(base, subdir)
        if (!dir.exists() && !dir.mkdirs()) {
            throw IOException("Cannot create downloads folder: ${dir.absolutePath}")
        }
        var dest = File(dir, filename)
        if (dest.exists()) {
            dest = File(dir, uniqueName(filename))
        }
        source.copyTo(dest, overwrite = true)
        MediaScannerConnection.scanFile(
            context,
            arrayOf(dest.absolutePath),
            arrayOf(mime),
            null,
        )
        return dest.absolutePath
    }

    private fun sanitizeFilename(name: String): String {
        val cleaned = name.trim().replace(Regex("[\\\\/:*?\"<>|]"), "_")
        return if (cleaned.isEmpty()) "download.bin" else cleaned
    }

    private fun uniqueName(filename: String): String {
        val dot = filename.lastIndexOf('.')
        val stamp = System.currentTimeMillis()
        return if (dot <= 0) {
            "${filename}_$stamp"
        } else {
            "${filename.substring(0, dot)}_$stamp${filename.substring(dot)}"
        }
    }

    private fun guessMime(filename: String): String {
        val ext = filename.substringAfterLast('.', "").lowercase()
        if (ext.isEmpty()) return "application/octet-stream"
        return MimeTypeMap.getSingleton().getMimeTypeFromExtension(ext)
            ?: when (ext) {
                "pdf" -> "application/pdf"
                "png" -> "image/png"
                "jpg", "jpeg" -> "image/jpeg"
                "zip" -> "application/zip"
                "txt" -> "text/plain"
                else -> "application/octet-stream"
            }
    }
}
