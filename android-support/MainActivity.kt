package com.avooza.avooza_tv

import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.avooza.player/trial")
            .setMethodCallHandler { call, result ->
                if (call.method != "deviceHash") {
                    result.notImplemented()
                } else if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) {
                    result.error("UNSUPPORTED", "Android 8 or later required", null)
                } else {
                    val id = Settings.Secure.getString(contentResolver, Settings.Secure.ANDROID_ID)
                    if (id.isNullOrBlank()) {
                        result.error("UNAVAILABLE", "Trial identifier unavailable", null)
                    } else {
                        // Only an app-specific hash leaves the device, never the raw ID.
                        val digest = MessageDigest.getInstance("SHA-256")
                            .digest(("avooza-player-trial-v1:" + id).toByteArray(Charsets.UTF_8))
                        result.success(digest.joinToString("") { "%02x".format(it.toInt() and 0xff) })
                    }
                }
            }
    }
}
