package com.kritha.app.wakeword

import android.Manifest
import android.app.role.RoleManager
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import android.service.voice.VoiceInteractionService
import android.util.Log
import android.view.WindowManager
import androidx.core.content.ContextCompat
import com.kritha.app.MainActivity
import com.kritha.app.accessibility.KrithaAccessibilityService
import com.kritha.app.notifications.KrithaNotificationListenerService
import com.kritha.app.voice.KrithaVoiceInteractionService
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel

internal class WakeWordBridge(
    private val activity: FlutterActivity,
    private val isOverlay: Boolean = false,
) {
    companion object {
        private const val TAG = "KrithaWakeWordBridge"
        private const val METHOD_CHANNEL = "com.kritha/wake_word"
        private const val EVENT_CHANNEL = "com.kritha/wake_word/events"

        @Volatile
        var isMainChatActive: Boolean = false
            private set
    }

    private var liveTalkWakeLock: PowerManager.WakeLock? = null

    fun register(engine: FlutterEngine) {
        MethodChannel(engine.dartExecutor.binaryMessenger, METHOD_CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "isRunning" -> result.success(WakeWordForegroundService.isRunning)
                    "isAvailable" -> result.success(WakeWordNative.available)
                    "start" -> start(result)
                    "stop" -> {
                        WakeWordForegroundService.stop(activity)
                        result.success(true)
                    }
                    "pauseListening" -> {
                        WakeWordForegroundService.pauseForMic()
                        result.success(true)
                    }
                    "resumeListening" -> {
                        WakeWordForegroundService.resumeAfterMic()
                        result.success(true)
                    }
                    "canDrawOverlays" -> {
                        val granted = Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                            Settings.canDrawOverlays(activity)
                        result.success(granted)
                    }
                    "requestOverlayPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M &&
                            !Settings.canDrawOverlays(activity)
                        ) {
                            val intent = Intent(
                                Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                Uri.parse("package:${activity.packageName}"),
                            )
                            activity.startActivity(intent)
                        }
                        result.success(true)
                    }
                    "dismissOverlay" -> {
                        KrithaOverlayActivity.stopIfActive()
                        result.success(true)
                    }
                    "openMainApp" -> {
                        val sessionId = call.argument<String>("sessionId")
                        val intent = Intent(activity, MainActivity::class.java).apply {
                            addFlags(
                                Intent.FLAG_ACTIVITY_NEW_TASK or
                                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
                            )
                            putExtra(MainActivity.EXTRA_NAVIGATE_ROUTE, "/chat")
                            if (!sessionId.isNullOrBlank()) {
                                putExtra(MainActivity.EXTRA_NAVIGATE_SESSION_ID, sessionId)
                            }
                        }
                        activity.startActivity(intent)
                        KrithaOverlayActivity.stopIfActive()
                        result.success(true)
                    }
                    "startLiveTalkNotification" -> {
                        val sessionId = call.argument<String>("sessionId")
                        WakeWordForegroundService.startLiveTalk(activity, sessionId)
                        result.success(true)
                    }
                    "updateLiveTalkNotification" -> {
                        val muted = call.argument<Boolean>("muted") ?: false
                        val sessionId = call.argument<String>("sessionId")
                        WakeWordForegroundService.updateLiveTalk(activity, muted, sessionId)
                        result.success(true)
                    }
                    "stopLiveTalkNotification" -> {
                        WakeWordForegroundService.stopLiveTalk(activity)
                        result.success(true)
                    }
                    "setKeepScreenOn" -> {
                        val enabled = call.argument<Boolean>("enabled") ?: false
                        setKeepScreenOn(enabled)
                        result.success(true)
                    }
                    "setMainChatActive" -> {
                        if (!isOverlay) {
                            isMainChatActive = call.argument<Boolean>("active") ?: false
                        }
                        result.success(true)
                    }
                    "isDefaultAssistant" -> result.success(isDefaultAssistant())
                    "openAssistantSettings" -> result.success(openAssistantSettings())
                    "isAccessibilityEnabled" -> result.success(KrithaAccessibilityService.isEnabled(activity))
                    "openAccessibilitySettings" -> result.success(openSystemAction(Settings.ACTION_ACCESSIBILITY_SETTINGS))
                    "isNotificationListenerEnabled" -> result.success(KrithaNotificationListenerService.isEnabled(activity))
                    "openNotificationListenerSettings" -> result.success(openSystemAction(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS))
                    else -> result.notImplemented()
                }
            }

        EventChannel(engine.dartExecutor.binaryMessenger, EVENT_CHANNEL)
            .setStreamHandler(object : EventChannel.StreamHandler {
                override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                    WakeWordEvents.listen(isOverlay, events)
                }

                override fun onCancel(arguments: Any?) {
                    WakeWordEvents.listen(isOverlay, null)
                }
            })
    }

    private fun start(result: MethodChannel.Result) {
        if (ContextCompat.checkSelfPermission(activity, Manifest.permission.RECORD_AUDIO) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            result.error("MIC_PERMISSION_REQUIRED", "Microphone permission is required for wake-word listening.", null)
            return
        }
        if (!WakeWordNative.available) {
            result.error("WAKEWORD_MODEL_UNAVAILABLE", "Wake-word inference is not available in this build.", null)
            return
        }
        try {
            WakeWordForegroundService.start(activity)
            result.success(true)
        } catch (error: Throwable) {
            Log.e(TAG, "Could not start wake-word service", error)
            result.error("WAKEWORD_START_FAILED", error.message, null)
        }
    }

    private fun setKeepScreenOn(enabled: Boolean) {
        activity.runOnUiThread {
            if (enabled) {
                activity.window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            } else {
                activity.window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
            }
        }
        if (enabled) {
            val pm = activity.getSystemService(Context.POWER_SERVICE) as? PowerManager
            val lock = liveTalkWakeLock ?: pm?.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                "${activity.packageName}:livetalk",
            )?.apply { setReferenceCounted(false) }
            liveTalkWakeLock = lock
            if (lock != null && !lock.isHeld) lock.acquire(30 * 60 * 1000L)
        } else {
            liveTalkWakeLock?.let { if (it.isHeld) it.release() }
        }
    }

    private fun isDefaultAssistant(): Boolean {
        return try {
            val component = ComponentName(activity, KrithaVoiceInteractionService::class.java)
            val activeService = VoiceInteractionService.isActiveService(activity, component)
            val secureVis = Settings.Secure.getString(
                activity.contentResolver,
                "voice_interaction_service",
            )
            val secureMatches = secureVis != null &&
                secureVis.contains(activity.packageName) &&
                secureVis.contains(KrithaVoiceInteractionService::class.java.simpleName)

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                val roleManager = activity.getSystemService(RoleManager::class.java)
                val roleHeld = roleManager?.isRoleHeld(RoleManager.ROLE_ASSISTANT) == true
                roleHeld && activeService && secureMatches
            } else {
                val assistantSetting = Settings.Secure.getString(activity.contentResolver, "assistant")
                val assistantMatches = assistantSetting != null && assistantSetting.contains(activity.packageName)
                assistantMatches && activeService && secureMatches
            }
        } catch (_: Exception) {
            false
        }
    }

    private fun openAssistantSettings(): Boolean {
        return openSystemAction(Settings.ACTION_VOICE_INPUT_SETTINGS)
    }

    private fun openSystemAction(action: String): Boolean {
        val intent = Intent(action).apply {
            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        }
        return try {
            activity.startActivity(intent)
            true
        } catch (_: Exception) {
            false
        }
    }
}
