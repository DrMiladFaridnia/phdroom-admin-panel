package com.acnoo.adminpro

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import androidx.core.content.ContextCompat
import com.pushfa.sdk.Pushfa
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    private var routeEventSink: EventChannel.EventSink? = null
    private var pendingRoute: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        captureRouteFromIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        captureRouteFromIntent(intent)
        pendingRoute?.let { emitRoute(it) }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smart_admin/pushfa")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "registerForPush" -> Pushfa.registerForPush { r ->
                        if (r.isSuccess) {
                            result.success(r.value?.subscriberId)
                        } else {
                            result.error("PUSHFA_REGISTER", r.error?.message, null)
                        }
                    }
                    "subscriberId" -> result.success(Pushfa.getSubscriberId())
                    "notificationsEnabled" -> result.success(Pushfa.areNotificationsEnabled(this))
                    "consumePendingRoute" -> {
                        val route = pendingRoute
                        pendingRoute = null
                        result.success(route)
                    }
                    else -> result.notImplemented()
                }
            }

        EventChannel(flutterEngine.dartExecutor.binaryMessenger, "smart_admin/pushfa_routes")
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    routeEventSink = events
                    pendingRoute?.let { emitRoute(it) }
                }

                override fun onCancel(arguments: Any?) {
                    routeEventSink = null
                }
            })

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "smart_admin/downloads")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "saveToDownloads" -> {
                        val args = call.arguments as? Map<*, *>
                        val path = args?.get("path") as? String
                        val filename = args?.get("filename") as? String
                        val mimeType = args?.get("mimeType") as? String
                        val subdir = (args?.get("subdir") as? String)
                            ?.takeIf { it.isNotBlank() }
                            ?: DownloadsSaver.APP_DOWNLOAD_FOLDER
                        if (path.isNullOrBlank() || filename.isNullOrBlank()) {
                            result.error("BAD_ARGS", "path and filename required", null)
                            return@setMethodCallHandler
                        }
                        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) {
                            val granted = ContextCompat.checkSelfPermission(
                                this,
                                Manifest.permission.WRITE_EXTERNAL_STORAGE,
                            ) == PackageManager.PERMISSION_GRANTED
                            if (!granted) {
                                result.error(
                                    "NEEDS_STORAGE_PERMISSION",
                                    "WRITE_EXTERNAL_STORAGE required below Android 10",
                                    null,
                                )
                                return@setMethodCallHandler
                            }
                        }
                        try {
                            val saved = DownloadsSaver.saveFromPath(
                                this,
                                path,
                                filename,
                                mimeType,
                                subdir,
                            )
                            result.success(saved)
                        } catch (e: Exception) {
                            result.error("SAVE_FAILED", e.message, null)
                        }
                    }
                    "appDownloadFolder" -> result.success(DownloadsSaver.APP_DOWNLOAD_FOLDER)
                    else -> result.notImplemented()
                }
            }
    }

    private fun captureRouteFromIntent(intent: Intent?) {
        if (intent == null) return
        val fromPushfa = intent.getStringExtra(Pushfa.EXTRA_TARGET_URL)
        val fromData = intent.data?.let { uriToAppRoute(it) }
        val route = normalizeAppRoute(fromPushfa) ?: fromData
        if (!route.isNullOrBlank()) {
            pendingRoute = route
        }
    }

    private fun emitRoute(route: String) {
        routeEventSink?.success(route)
        pendingRoute = null
    }

    private fun uriToAppRoute(uri: Uri): String? {
        // hatef://open?r=/customer-dashboard/private-chat%3FticketId%3D1
        if (uri.scheme == "hatef" && (uri.host == "open" || uri.host == "app")) {
            val r = uri.getQueryParameter("r")
            if (!r.isNullOrBlank()) return normalizeAppRoute(r)
            val path = uri.path
            if (!path.isNullOrBlank() && path != "/") {
                val q = uri.encodedQuery?.let { "?$it" } ?: ""
                return normalizeAppRoute(path + q)
            }
        }
        // مسیر نسبی که گاهی مستقیم در data می‌آید
        if (uri.scheme == null || uri.scheme == "https" || uri.scheme == "http") {
            val path = uri.path
            if (!path.isNullOrBlank() && path.startsWith("/customer-dashboard")) {
                val q = uri.encodedQuery?.let { "?$it" } ?: ""
                return path + q
            }
            if (!path.isNullOrBlank() && path.startsWith("/support")) {
                val q = uri.encodedQuery?.let { "?$it" } ?: ""
                return path + q
            }
        }
        return null
    }

    private fun normalizeAppRoute(raw: String?): String? {
        if (raw.isNullOrBlank()) return null
        var s = raw.trim()
        if (s.startsWith("hatef://")) {
            return uriToAppRoute(Uri.parse(s))
        }
        // اگر پوشفا دامنه سرویس را چسباند، فقط path اپ را نگه دار
        if (s.startsWith("http://") || s.startsWith("https://")) {
            val uri = Uri.parse(s)
            val path = uri.path ?: return null
            if (!path.startsWith("/")) return null
            val q = uri.encodedQuery?.let { "?$it" } ?: ""
            s = path + q
        }
        if (!s.startsWith("/")) return null
        return s
    }
}
