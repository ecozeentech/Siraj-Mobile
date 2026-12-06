package com.sirajmuslim.siraj_muslim

import android.webkit.CookieManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            "com.sirajmuslim.app/cookies",
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getCookieHeader" -> {
                    val url = call.argument<String>("url")
                    if (url.isNullOrBlank()) {
                        result.success(null)
                        return@setMethodCallHandler
                    }
                    val manager = CookieManager.getInstance()
                    manager.flush()
                    result.success(manager.getCookie(url))
                }
                else -> result.notImplemented()
            }
        }
    }
}
