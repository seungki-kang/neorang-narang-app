package com.jesuslab.neorangnarang

import android.content.Intent
import android.net.Uri
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private var channel: MethodChannel? = null
    private var commonAuthCallbackChannel: MethodChannel? = null
    private var commonAuthCallbackPending = false
    private var ready = false
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        CommonSessionVault.install(this, flutterEngine)
        CommonRecordBackupCrypto.install(this, flutterEngine)
        // Cold starts have no in-memory PKCE transaction; discard return intents.
        intent?.data = null
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "jesuslife/mobile_browser")
        commonAuthCallbackChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "jesuslife/neorang_common_auth_callback")
        channel?.setMethodCallHandler { call, result ->
            when (call.method) {
                "ready" -> { ready = true; result.success(null) }
                "open" -> {
                    val uri = (call.arguments as? String)?.let { Uri.parse(it) }
                    if (uri == null || uri.scheme != "http" || uri.host != "127.0.0.1" ||
                        uri.port != 8000 || uri.path != "/api/v1/mobile/authorize") {
                        result.error("invalid_uri", "Unable to open login", null)
                    } else {
                        try {
                            startActivity(Intent(Intent.ACTION_VIEW, uri).addCategory(Intent.CATEGORY_BROWSABLE))
                            commonAuthCallbackPending = false
                            result.success(null)
                        } catch (_: Exception) { result.error("browser_unavailable", "Unable to open login", null) }
                    }
                }
                "openCommonAuth" -> {
                    val uri = (call.arguments as? String)?.let { Uri.parse(it) }
                    val debug = (applicationInfo.flags and android.content.pm.ApplicationInfo.FLAG_DEBUGGABLE) != 0
                    val isLoopback = uri != null && uri.scheme == "http" &&
                        uri.host == "127.0.0.1" && uri.port == 8000
                    val isPublicHttps = uri != null && uri.scheme == "https" &&
                        uri.host == "api.jesuslifeone.com" && (uri.port == -1 || uri.port == 443)
                    if (!debug || uri == null || (!isLoopback && !isPublicHttps) ||
                        uri.userInfo != null || uri.fragment != null ||
                        uri.path != "/api/v1/mobile/neorang-narang/authorize" ||
                        uri.queryParameterNames != setOf("state") ||
                        uri.getQueryParameters("state").size != 1 ||
                        !Regex("^[A-Za-z0-9_-]{43}$").matches(uri.getQueryParameter("state") ?: "")) {
                        result.error("invalid_uri", "Unable to open login", null)
                    } else {
                        try {
                            startActivity(Intent(Intent.ACTION_VIEW, uri).addCategory(Intent.CATEGORY_BROWSABLE))
                            commonAuthCallbackPending = true
                            result.success(null)
                        } catch (_: Exception) { result.error("browser_unavailable", "Unable to open login", null) }
                    }
                }
                else -> result.notImplemented()
            }
        }
    }
    override fun onNewIntent(intent: Intent) {
        val uri = intent.data
        intent.data = null
        super.onNewIntent(intent)
        if (ready && uri?.scheme == "jesuslife-poc" && uri.host == "auth" && uri.path == "/complete/android") {
            val callbackChannel = if (commonAuthCallbackPending) commonAuthCallbackChannel else channel
            commonAuthCallbackPending = false
            callbackChannel?.invokeMethod("returnUri", uri.toString())
        }
    }
}
