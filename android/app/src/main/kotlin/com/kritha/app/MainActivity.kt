package com.kritha.app

import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import com.kritha.app.downloads.DownloadNotificationBridge
import com.kritha.app.tools.DeviceToolsBridge
import com.kritha.app.tools.LocalEmbeddingsBridge
import com.kritha.app.wakeword.WakeWordBridge
import com.kritha.app.wakeword.WakeWordEvents

class MainActivity : FlutterActivity() {
    companion object {
        const val EXTRA_WAKE_WORD_CONFIDENCE = "kritha.wake_word.confidence"
        const val EXTRA_NAVIGATE_ROUTE = "kritha.navigate.route"
        const val EXTRA_NAVIGATE_SESSION_ID = "kritha.navigate.sessionId"
        const val EXTRA_NAVIGATE_MODEL_ID = "kritha.navigate.modelId"
        const val EXTRA_NAVIGATE_OPEN_ARTIFACTS = "kritha.navigate.openArtifacts"

        @Volatile
        var isResumed: Boolean = false
            private set
    }

    private var deviceToolsBridge: DeviceToolsBridge? = null

    override fun onResume() {
        super.onResume()
        isResumed = true
    }

    override fun onPause() {
        isResumed = false
        super.onPause()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        WakeWordBridge(this, isOverlay = false).register(flutterEngine)
        DownloadNotificationBridge(flutterEngine.dartExecutor.binaryMessenger, this).register()
        val toolsBridge = DeviceToolsBridge(flutterEngine.dartExecutor.binaryMessenger, this)
        toolsBridge.register()
        deviceToolsBridge = toolsBridge
        LocalEmbeddingsBridge(flutterEngine.dartExecutor.binaryMessenger).register()
        intent?.let { handleIntentExtras(it) }
    }

    override fun onNewIntent(intent: android.content.Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntentExtras(intent)
    }

    private fun handleIntentExtras(intent: android.content.Intent) {
        if (intent.hasExtra(EXTRA_WAKE_WORD_CONFIDENCE)) {
            WakeWordEvents.emitToMain(intent.getFloatExtra(EXTRA_WAKE_WORD_CONFIDENCE, 0f))
            intent.removeExtra(EXTRA_WAKE_WORD_CONFIDENCE)
        }
        val route = intent.getStringExtra(EXTRA_NAVIGATE_ROUTE)
        if (!route.isNullOrBlank()) {
            val sessionId = intent.getStringExtra(EXTRA_NAVIGATE_SESSION_ID)
            val modelId = intent.getStringExtra(EXTRA_NAVIGATE_MODEL_ID)
            val openArtifacts = intent.getBooleanExtra(EXTRA_NAVIGATE_OPEN_ARTIFACTS, false)
            intent.removeExtra(EXTRA_NAVIGATE_ROUTE)
            intent.removeExtra(EXTRA_NAVIGATE_SESSION_ID)
            intent.removeExtra(EXTRA_NAVIGATE_MODEL_ID)
            intent.removeExtra(EXTRA_NAVIGATE_OPEN_ARTIFACTS)
            WakeWordEvents.emitNavigate(
                route = route,
                sessionId = sessionId,
                modelId = modelId,
                openArtifacts = openArtifacts,
            )
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray,
    ) {
        if (deviceToolsBridge?.onRequestPermissionsResult(requestCode, grantResults) == true) {
            return
        }
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
    }
}
