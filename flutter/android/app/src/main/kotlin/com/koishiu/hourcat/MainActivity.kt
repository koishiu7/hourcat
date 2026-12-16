package com.koishiu.hourcat

import android.Manifest
import android.app.Activity
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.provider.OpenableColumns
import android.provider.Telephony
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.nio.ByteBuffer
import java.nio.charset.Charset
import java.nio.charset.CodingErrorAction

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.koishiu.hourcat/native"
        private const val REQ_READ_SMS = 9101
        private const val REQ_PICK_FILE = 9102
        private const val GOOGLE_TASKS_PKG = "com.google.android.apps.tasks"
    }

    private var pendingSmsResult: MethodChannel.Result? = null
    private var pendingSmsDays: Int = 7
    private var pendingFileResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "readRecentSms" -> {
                        val days = (call.argument<Int>("days") ?: 7).coerceIn(1, 30)
                        handleReadSms(days, result)
                    }
                    "pickTextFile" -> {
                        handlePickFile(result)
                    }
                    "openGoogleTasks" -> {
                        handleOpenGoogleTasks(result)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun handleOpenGoogleTasks(result: MethodChannel.Result) {
        try {
            val launchIntent = packageManager.getLaunchIntentForPackage(GOOGLE_TASKS_PKG)
            if (launchIntent != null) {
                launchIntent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                startActivity(launchIntent)
                result.success(mapOf("status" to "ok", "target" to "app"))
                return
            }
            val webIntent = Intent(Intent.ACTION_VIEW, Uri.parse("https://tasks.google.com/")).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            }
            startActivity(webIntent)
            result.success(mapOf("status" to "ok", "target" to "web"))
        } catch (e: Exception) {
            result.success(mapOf("status" to "error", "error" to (e.message ?: "Failed to open Google Tasks")))
        }
    }

    private fun handleReadSms(days: Int, result: MethodChannel.Result) {
        val granted = ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.READ_SMS
        ) == PackageManager.PERMISSION_GRANTED
        if (granted) {
            querySmsAndReply(days, result)
        } else {
            pendingSmsResult = result
            pendingSmsDays = days
            ActivityCompat.requestPermissions(
                this,
                arrayOf(Manifest.permission.READ_SMS),
                REQ_READ_SMS
            )
        }
    }

    private fun querySmsAndReply(days: Int, result: MethodChannel.Result) {
        try {
            val cutoff = System.currentTimeMillis() - days.toLong() * 24L * 60L * 60L * 1000L
            val messages = mutableListOf<Map<String, Any>>()
            val cursor = contentResolver.query(
                Telephony.Sms.Inbox.CONTENT_URI,
                arrayOf(
                    Telephony.Sms._ID,
                    Telephony.Sms.ADDRESS,
                    Telephony.Sms.BODY,
                    Telephony.Sms.DATE
                ),
                "${Telephony.Sms.DATE} >= ?",
                arrayOf(cutoff.toString()),
                "${Telephony.Sms.DATE} DESC"
            )
            cursor?.use { c ->
                val idIdx = c.getColumnIndex(Telephony.Sms._ID)
                val addrIdx = c.getColumnIndex(Telephony.Sms.ADDRESS)
                val bodyIdx = c.getColumnIndex(Telephony.Sms.BODY)
                val dateIdx = c.getColumnIndex(Telephony.Sms.DATE)
                var count = 0
                while (c.moveToNext() && count < 120) {
                    val id = if (idIdx >= 0) c.getString(idIdx) ?: "" else ""
                    val addr = if (addrIdx >= 0) c.getString(addrIdx) ?: "" else ""
                    val body = if (bodyIdx >= 0) c.getString(bodyIdx) ?: "" else ""
                    val dateMs = if (dateIdx >= 0) c.getLong(dateIdx) else System.currentTimeMillis()
                    messages.add(
                        mapOf(
                            "id" to id,
                            "address" to addr,
                            "body" to body,
                            "dateMs" to dateMs
                        )
                    )
                    count++
                }
            }
            result.success(mapOf("status" to "ok", "messages" to messages))
        } catch (e: Exception) {
            result.success(mapOf("status" to "error", "error" to (e.message ?: "Failed to read SMS")))
        }
    }

    private fun handlePickFile(result: MethodChannel.Result) {
        try {
            pendingFileResult = result
            // Use pure "*/*" without EXTRA_MIME_TYPES so Android SAF never greys out .csv/.json
            // files whose provider reports application/octet-stream or text/comma-separated-values.
            val intent = Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                addCategory(Intent.CATEGORY_OPENABLE)
                type = "*/*"
            }
            @Suppress("DEPRECATION")
            startActivityForResult(intent, REQ_PICK_FILE)
        } catch (e: Exception) {
            pendingFileResult = null
            result.success(mapOf("status" to "error", "error" to (e.message ?: "Failed to open picker")))
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_READ_SMS) {
            val res = pendingSmsResult
            pendingSmsResult = null
            if (res != null) {
                if (grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED) {
                    querySmsAndReply(pendingSmsDays, res)
                } else {
                    res.success(mapOf("status" to "denied"))
                }
            }
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == REQ_PICK_FILE) {
            val res = pendingFileResult
            pendingFileResult = null
            if (res == null) return
            if (resultCode != Activity.RESULT_OK || data?.data == null) {
                res.success(mapOf("status" to "cancelled"))
                return
            }
            try {
                val uri = data.data!!
                val name = queryDisplayName(uri) ?: "selected_file"
                val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
                    ?: ByteArray(0)
                val text = decodeUtf8OrGbk(bytes)
                res.success(mapOf("status" to "ok", "name" to name, "content" to text))
            } catch (e: Exception) {
                res.success(mapOf("status" to "error", "error" to (e.message ?: "Failed to read file")))
            }
        }
    }

    private fun queryDisplayName(uri: Uri): String? {
        return try {
            contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
                ?.use { c ->
                    if (c.moveToFirst()) c.getString(0) else null
                }
        } catch (_: Exception) {
            null
        }
    }

    private fun decodeUtf8OrGbk(bytes: ByteArray): String {
        val raw = try {
            val decoder = Charsets.UTF_8.newDecoder()
                .onMalformedInput(CodingErrorAction.REPORT)
                .onUnmappableCharacter(CodingErrorAction.REPORT)
            decoder.decode(ByteBuffer.wrap(bytes)).toString()
        } catch (_: Exception) {
            try {
                String(bytes, Charset.forName("GB18030"))
            } catch (_: Exception) {
                String(bytes, Charsets.UTF_8)
            }
        }
        return raw.removePrefix("\uFEFF")
    }
}
