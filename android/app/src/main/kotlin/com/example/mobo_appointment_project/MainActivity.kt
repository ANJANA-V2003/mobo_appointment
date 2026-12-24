package com.example.mobo_appointment_project

import android.webkit.CookieManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterFragmentActivity() {

    private val CHANNEL = "com.mobo.app/cookie_manager"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            CHANNEL
        ).setMethodCallHandler { call, result ->

            when (call.method) {
                "getCookies" -> {
                    val url = call.argument<String>("url")

                    if (url.isNullOrEmpty()) {
                        result.error("INVALID_URL", "URL is required", null)
                    } else {
                        result.success(CookieManager.getInstance().getCookie(url))
                    }
                }
                "clearCookies" -> {
                    CookieManager.getInstance().removeAllCookies { success ->
                        CookieManager.getInstance().flush()
                        result.success(success)
                    }
                }

                else -> result.notImplemented()
            }
        }
    }
}
