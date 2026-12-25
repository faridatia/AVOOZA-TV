package com.avooza.avooza_tv

import android.os.Build
import android.util.Base64
import com.google.android.play.core.integrity.IntegrityManagerFactory
import com.google.android.play.core.integrity.StandardIntegrityManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.security.MessageDigest

class MainActivity : FlutterActivity() {
    private var provider: StandardIntegrityManager.StandardIntegrityTokenProvider? = null

    private fun proof(project: Long, binding: String, result: MethodChannel.Result) {
        val hash = Base64.encodeToString(MessageDigest.getInstance("SHA-256")
            .digest(binding.toByteArray(Charsets.UTF_8)), Base64.URL_SAFE or Base64.NO_WRAP or Base64.NO_PADDING)
        fun issue(p: StandardIntegrityManager.StandardIntegrityTokenProvider) {
            val request = StandardIntegrityManager.StandardIntegrityTokenRequest.builder()
                .setRequestHash(hash).build()
            p.request(request).addOnSuccessListener { result.success(it.token()) }
                .addOnFailureListener { provider = null; result.error("PROOF", "Verification unavailable", null) }
        }
        val cached = provider
        if (cached != null) { issue(cached); return }
        IntegrityManagerFactory.createStandard(applicationContext).prepareIntegrityToken(
            StandardIntegrityManager.PrepareIntegrityTokenRequest.builder().setCloudProjectNumber(project).build()
        ).addOnSuccessListener { provider = it; issue(it) }
         .addOnFailureListener { result.error("PROOF", "Verification unavailable", null) }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.avooza.player/trial")
            .setMethodCallHandler { call, result ->
                if (call.method == "integrity") {
                    proof(call.argument<Number>("project")!!.toLong(), call.argument<String>("binding")!!, result)
                } else if (call.method != "deviceHash") {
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
