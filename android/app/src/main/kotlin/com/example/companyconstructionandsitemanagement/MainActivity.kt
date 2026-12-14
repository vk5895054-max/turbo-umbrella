package com.example.companyconstructionandsitemanagement

import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File

class MainActivity : FlutterActivity() {
    private val channelName = "com.example.companyconstructionandsitemanagement/export"
    private val createDocReq = 4109

    private var pendingSaveResult: MethodChannel.Result? = null
    private var pendingSaveBytes: ByteArray? = null
    private var pendingSaveName: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveCsv" -> {
                        val fileName = call.argument<String>("fileName") ?: "export.csv"
                        val content = call.argument<String>("content") ?: ""
                        handleSaveCsv(fileName, content, result)
                    }

                    "share" -> {
                        val title = call.argument<String>("title") ?: "Share"
                        val text = call.argument<String>("text") ?: ""
                        val fileName = call.argument<String>("fileName")
                        val csvContent = call.argument<String>("csvContent")
                        try {
                            shareSummaryOrCsv(title, text, fileName, csvContent)
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("SHARE_ERROR", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    private fun handleSaveCsv(fileName: String, content: String, result: MethodChannel.Result) {
        val safeName = if (fileName.endsWith(".csv", ignoreCase = true)) fileName else "$fileName.csv"
        val bytes = content.toByteArray(Charsets.UTF_8)

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            try {
                val saved = saveViaMediaStore(safeName, bytes)
                result.success(saved)
                return
            } catch (_: Exception) {
                // Fall back to system document picker into Downloads below.
            }
        }

        // System Save picker (works across all Android versions/OEMs with zero permissions).
        pendingSaveResult?.error("CANCELLED", "Superseded by another save", null)
        pendingSaveResult = result
        pendingSaveBytes = bytes
        pendingSaveName = safeName

        val intent = Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
            addCategory(Intent.CATEGORY_OPENABLE)
            type = "text/csv"
            putExtra(Intent.EXTRA_TITLE, safeName)
        }
        startActivityForResult(intent, createDocReq)
    }

    private fun saveViaMediaStore(safeName: String, bytes: ByteArray): String {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
            throw IllegalStateException("MediaStore.Downloads requires Android 10+")
        }
        val resolver = applicationContext.contentResolver
        val mimeCandidates = listOf("text/csv", "text/comma-separated-values", "text/plain")
        var lastError: Exception? = null

        for (mime in mimeCandidates) {
            try {
                val values = ContentValues().apply {
                    put(MediaStore.Downloads.DISPLAY_NAME, safeName)
                    put(MediaStore.Downloads.MIME_TYPE, mime)
                    put(MediaStore.Downloads.RELATIVE_PATH, Environment.DIRECTORY_DOWNLOADS)
                    put(MediaStore.Downloads.IS_PENDING, 1)
                }
                val uri = resolver.insert(MediaStore.Downloads.EXTERNAL_CONTENT_URI, values)
                    ?: continue

                try {
                    resolver.openOutputStream(uri, "w")?.use { stream ->
                        stream.write(bytes)
                        stream.flush()
                    } ?: throw IllegalStateException("Unable to open output stream")

                    val doneValues = ContentValues().apply {
                        put(MediaStore.Downloads.IS_PENDING, 0)
                    }
                    resolver.update(uri, doneValues, null, null)

                    var actualName = safeName
                    var filePath: String? = null
                    resolver.query(
                        uri,
                        arrayOf(MediaStore.MediaColumns.DISPLAY_NAME, MediaStore.MediaColumns.DATA),
                        null,
                        null,
                        null,
                    )?.use { cursor ->
                        if (cursor.moveToFirst()) {
                            val nameIdx = cursor.getColumnIndex(MediaStore.MediaColumns.DISPLAY_NAME)
                            if (nameIdx >= 0 && !cursor.isNull(nameIdx)) {
                                actualName = cursor.getString(nameIdx)
                            }
                            val dataIdx = cursor.getColumnIndex(MediaStore.MediaColumns.DATA)
                            if (dataIdx >= 0 && !cursor.isNull(dataIdx)) {
                                filePath = cursor.getString(dataIdx)
                            }
                        }
                    }

                    if (!filePath.isNullOrBlank()) {
                        MediaScannerConnection.scanFile(
                            applicationContext,
                            arrayOf(filePath),
                            arrayOf(mime),
                            null,
                        )
                    }
                    return "Downloads/$actualName"
                } catch (writeErr: Exception) {
                    try {
                        resolver.delete(uri, null, null)
                    } catch (_: Exception) {}
                    throw writeErr
                }
            } catch (e: Exception) {
                lastError = e
            }
        }
        throw lastError ?: IllegalStateException("Unable to write to Downloads")
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != createDocReq) return

        val res = pendingSaveResult
        val bytes = pendingSaveBytes
        val name = pendingSaveName ?: "export.csv"
        pendingSaveResult = null
        pendingSaveBytes = null
        pendingSaveName = null

        if (resultCode != Activity.RESULT_OK || data?.data == null || bytes == null) {
            res?.error("CANCELLED", "Save cancelled", null)
            return
        }

        try {
            val uri = data.data!!
            contentResolver.openOutputStream(uri, "w")?.use { stream ->
                stream.write(bytes)
                stream.flush()
            } ?: throw IllegalStateException("Unable to open chosen file")
            res?.success(name)
        } catch (e: Exception) {
            res?.error("SAVE_ERROR", e.message, null)
        }
    }

    private fun shareSummaryOrCsv(
        title: String,
        text: String,
        fileName: String?,
        csvContent: String?,
    ) {
        val intent = if (!csvContent.isNullOrEmpty() && !fileName.isNullOrBlank()) {
            val safeName = if (fileName.endsWith(".csv", ignoreCase = true)) fileName else "$fileName.csv"
            val exportDir = File(cacheDir, "exports").apply { mkdirs() }
            val file = File(exportDir, safeName)
            file.writeText(csvContent, Charsets.UTF_8)
            val uri = FileProvider.getUriForFile(
                this,
                "${applicationContext.packageName}.fileprovider",
                file,
            )
            Intent(Intent.ACTION_SEND).apply {
                type = "text/csv"
                putExtra(Intent.EXTRA_SUBJECT, title)
                putExtra(Intent.EXTRA_TEXT, text)
                putExtra(Intent.EXTRA_STREAM, uri)
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
        } else {
            Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                putExtra(Intent.EXTRA_SUBJECT, title)
                putExtra(Intent.EXTRA_TEXT, text)
            }
        }
        startActivity(Intent.createChooser(intent, title))
    }
}
