package com.fictiva.fictiva_read

import android.view.WindowManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // The reader turns this on so chapters cannot be screenshotted or screen-recorded.
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "fictiva/secure").setMethodCallHandler { call, result ->
            when (call.method) {
                "on" -> runOnUiThread { window.addFlags(WindowManager.LayoutParams.FLAG_SECURE) }
                "off" -> runOnUiThread { window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE) }
            }
            result.success(null)
        }
    }
}
