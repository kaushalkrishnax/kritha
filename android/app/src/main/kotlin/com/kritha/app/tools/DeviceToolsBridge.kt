package com.kritha.app.tools

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.media.AudioManager
import android.net.Uri
import android.os.BatteryManager
import android.os.Build
import android.os.Environment
import android.os.StatFs
import android.provider.AlarmClock
import android.provider.MediaStore
import android.provider.Settings
import android.view.KeyEvent
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

class DeviceToolsBridge(
    private val messenger: BinaryMessenger,
    private val activity: Activity,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "com.kritha/device_tools"
    }

    private var torchEnabled = false

    fun register() {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "toggle_flashlight" -> handleFlashlight(call, result)
                "toggle_wifi" -> openPanelOrSettings(Settings.Panel.ACTION_WIFI, Settings.ACTION_WIFI_SETTINGS, result, "toggle_wifi")
                "toggle_bluetooth" -> openSettings(Settings.ACTION_BLUETOOTH_SETTINGS, result, "toggle_bluetooth")
                "toggle_mobile_data" -> openPanelOrSettings(Settings.Panel.ACTION_INTERNET_CONNECTIVITY, Settings.ACTION_DATA_ROAMING_SETTINGS, result, "toggle_mobile_data")
                "toggle_airplane_mode" -> openSettings(Settings.ACTION_AIRPLANE_MODE_SETTINGS, result, "toggle_airplane_mode")
                "toggle_dnd" -> openSettings(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS, result, "toggle_dnd")
                "toggle_battery_saver" -> openSettings(Settings.ACTION_BATTERY_SAVER_SETTINGS, result, "toggle_battery_saver")
                "toggle_nfc" -> openPanelOrSettings(Settings.Panel.ACTION_NFC, Settings.ACTION_NFC_SETTINGS, result, "toggle_nfc")
                "toggle_hotspot" -> openSettings("android.settings.TETHER_SETTINGS", result, "toggle_hotspot")
                "toggle_location" -> openSettings(Settings.ACTION_LOCATION_SOURCE_SETTINGS, result, "toggle_location")
                "toggle_auto_rotate" -> openSettings(Settings.ACTION_DISPLAY_SETTINGS, result, "toggle_auto_rotate")
                "toggle_dark_mode" -> openSettings(Settings.ACTION_DISPLAY_SETTINGS, result, "toggle_dark_mode")
                "set_volume" -> handleVolume(call, result)
                "mute_audio" -> handleMute(call, result)
                "set_brightness" -> openSettings(Settings.ACTION_DISPLAY_SETTINGS, result, "set_brightness")
                "set_screen_timeout" -> openSettings(Settings.ACTION_DISPLAY_SETTINGS, result, "set_screen_timeout")
                "set_alarm" -> handleSetAlarm(call, result)
                "show_alarms" -> handleShowAlarms(result)
                "set_timer" -> handleSetTimer(call, result)
                "control_stopwatch" -> openSettings(AlarmClock.ACTION_SHOW_ALARMS, result, "control_stopwatch")
                "take_photo" -> handleTakePhoto(call, result)
                "get_battery_status" -> handleBatteryStatus(result)
                "get_storage_status" -> handleStorageStatus(result)
                "launch_app" -> handleLaunchApp(call, result)
                "open_url" -> handleOpenUrl(call, result)
                "control_media_playback" -> handleMediaPlayback(call, result)
                "google_play_store" -> handlePlayStore(call, result)
                "open_settings_page" -> handleSettingsPage(call, result)
                else -> result.success(mapOf("status" to "ok", "action" to call.method, "handled" to "dart_fallback"))
            }
        } catch (e: Exception) {
            result.error("DEVICE_TOOL_ERROR", e.message ?: "Execution failed", null)
        }
    }

    private fun handleFlashlight(call: MethodCall, result: MethodChannel.Result) {
        val state = call.argument<String>("state") ?: "toggle"
        val cameraManager = activity.getSystemService(Context.CAMERA_SERVICE) as CameraManager
        val cameraId = cameraManager.cameraIdList.firstOrNull { id ->
            cameraManager.getCameraCharacteristics(id)
                .get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
        }
        if (cameraId == null) {
            result.success(mapOf("status" to "unavailable", "action" to "toggle_flashlight"))
            return
        }
        val next = when (state) {
            "on" -> true
            "off" -> false
            else -> !torchEnabled
        }
        cameraManager.setTorchMode(cameraId, next)
        torchEnabled = next
        result.success(mapOf("status" to "ok", "action" to "toggle_flashlight", "state" to if (next) "on" else "off"))
    }

    private fun handleVolume(call: MethodCall, result: MethodChannel.Result) {
        val audio = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val stream = when (call.argument<String>("stream")) {
            "ring" -> AudioManager.STREAM_RING
            "alarm" -> AudioManager.STREAM_ALARM
            "notification" -> AudioManager.STREAM_NOTIFICATION
            else -> AudioManager.STREAM_MUSIC
        }
        val level = call.argument<Int>("level")
        val direction = call.argument<String>("direction")
        val max = audio.getStreamMaxVolume(stream)
        if (level != null) {
            val clamped = ((level.coerceIn(0, 100) / 100.0) * max).toInt()
            audio.setStreamVolume(stream, clamped, AudioManager.FLAG_SHOW_UI)
        } else if (direction == "up") {
            audio.adjustStreamVolume(stream, AudioManager.ADJUST_RAISE, AudioManager.FLAG_SHOW_UI)
        } else if (direction == "down") {
            audio.adjustStreamVolume(stream, AudioManager.ADJUST_LOWER, AudioManager.FLAG_SHOW_UI)
        }
        result.success(mapOf("status" to "ok", "action" to "set_volume", "current" to audio.getStreamVolume(stream), "max" to max))
    }

    private fun handleMute(call: MethodCall, result: MethodChannel.Result) {
        val audio = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val mute = call.argument<Boolean>("mute") ?: true
        val direction = if (mute) AudioManager.ADJUST_MUTE else AudioManager.ADJUST_UNMUTE
        audio.adjustStreamVolume(AudioManager.STREAM_MUSIC, direction, AudioManager.FLAG_SHOW_UI)
        result.success(mapOf("status" to "ok", "action" to "mute_audio", "muted" to mute))
    }

    private fun handleSetAlarm(call: MethodCall, result: MethodChannel.Result) {
        val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
            call.argument<Int>("hour")?.let { putExtra(AlarmClock.EXTRA_HOUR, it) }
            call.argument<Int>("minute")?.let { putExtra(AlarmClock.EXTRA_MINUTES, it) }
            call.argument<String>("label")?.let { putExtra(AlarmClock.EXTRA_MESSAGE, it) }
            putExtra(AlarmClock.EXTRA_SKIP_UI, true)
        }
        activity.startActivity(intent)
        result.success(mapOf("status" to "ok", "action" to "set_alarm"))
    }

    private fun handleShowAlarms(result: MethodChannel.Result) {
        activity.startActivity(Intent(AlarmClock.ACTION_SHOW_ALARMS))
        result.success(mapOf("status" to "ok", "action" to "show_alarms"))
    }

    private fun handleSetTimer(call: MethodCall, result: MethodChannel.Result) {
        val seconds = call.argument<Int>("duration_seconds") ?: 60
        val intent = Intent(AlarmClock.ACTION_SET_TIMER).apply {
            putExtra(AlarmClock.EXTRA_LENGTH, seconds)
            call.argument<String>("label")?.let { putExtra(AlarmClock.EXTRA_MESSAGE, it) }
            putExtra(AlarmClock.EXTRA_SKIP_UI, true)
        }
        activity.startActivity(intent)
        result.success(mapOf("status" to "ok", "action" to "set_timer", "duration_seconds" to seconds))
    }

    private fun handleTakePhoto(call: MethodCall, result: MethodChannel.Result) {
        val intent = Intent(MediaStore.INTENT_ACTION_STILL_IMAGE_CAMERA)
        activity.startActivity(intent)
        result.success(mapOf("status" to "ok", "action" to "take_photo"))
    }

    private fun handleBatteryStatus(result: MethodChannel.Result) {
        val bm = activity.getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        val level = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        val charging = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) bm.isCharging else false
        result.success(mapOf("status" to "ok", "action" to "get_battery_status", "percentage" to level, "is_charging" to charging))
    }

    private fun handleStorageStatus(result: MethodChannel.Result) {
        val stat = StatFs(Environment.getDataDirectory().path)
        val totalBytes = stat.blockCountLong * stat.blockSizeLong
        val freeBytes = stat.availableBlocksLong * stat.blockSizeLong
        result.success(mapOf(
            "status" to "ok",
            "action" to "get_storage_status",
            "total_gb" to String.format("%.2f", totalBytes / (1024.0 * 1024.0 * 1024.0)),
            "free_gb" to String.format("%.2f", freeBytes / (1024.0 * 1024.0 * 1024.0)),
        ))
    }

    private fun handleLaunchApp(call: MethodCall, result: MethodChannel.Result) {
        val query = (call.argument<String>("app_name") ?: call.argument<String>("package_name") ?: "").trim()
        val pm = activity.packageManager
        val direct = pm.getLaunchIntentForPackage(query)
        if (direct != null) {
            activity.startActivity(direct)
            result.success(mapOf("status" to "ok", "action" to "launch_app", "target" to query))
            return
        }
        result.success(mapOf("status" to "not_found", "action" to "launch_app", "target" to query))
    }

    private fun handleOpenUrl(call: MethodCall, result: MethodChannel.Result) {
        val url = call.argument<String>("url") ?: ""
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
        activity.startActivity(intent)
        result.success(mapOf("status" to "ok", "action" to "open_url", "url" to url))
    }

    private fun handleMediaPlayback(call: MethodCall, result: MethodChannel.Result) {
        val audio = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val command = call.argument<String>("action") ?: "play_pause"
        val keyCode = when (command) {
            "play" -> KeyEvent.KEYCODE_MEDIA_PLAY
            "pause" -> KeyEvent.KEYCODE_MEDIA_PAUSE
            "next" -> KeyEvent.KEYCODE_MEDIA_NEXT
            "previous" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            "stop" -> KeyEvent.KEYCODE_MEDIA_STOP
            else -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
        }
        audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
        audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_UP, keyCode))
        result.success(mapOf("status" to "ok", "action" to "control_media_playback", "command" to command))
    }

    private fun handlePlayStore(call: MethodCall, result: MethodChannel.Result) {
        val query = call.argument<String>("query") ?: ""
        val uri = if (query.isNotEmpty()) {
            Uri.parse("market://search?q=${Uri.encode(query)}")
        } else {
            Uri.parse("market://details?id=${activity.packageName}")
        }
        activity.startActivity(Intent(Intent.ACTION_VIEW, uri))
        result.success(mapOf("status" to "ok", "action" to "google_play_store", "query" to query))
    }

    private fun handleSettingsPage(call: MethodCall, result: MethodChannel.Result) {
        val page = call.argument<String>("page") ?: ""
        val action = when (page.lowercase()) {
            "wifi" -> Settings.ACTION_WIFI_SETTINGS
            "bluetooth" -> Settings.ACTION_BLUETOOTH_SETTINGS
            "display" -> Settings.ACTION_DISPLAY_SETTINGS
            "sound" -> Settings.ACTION_SOUND_SETTINGS
            "battery" -> Settings.ACTION_BATTERY_SAVER_SETTINGS
            "storage" -> Settings.ACTION_INTERNAL_STORAGE_SETTINGS
            "location" -> Settings.ACTION_LOCATION_SOURCE_SETTINGS
            "apps" -> Settings.ACTION_APPLICATION_SETTINGS
            else -> Settings.ACTION_SETTINGS
        }
        openSettings(action, result, "open_settings_page")
    }

    private fun openPanelOrSettings(panelAction: String, fallbackAction: String, result: MethodChannel.Result, toolName: String) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            activity.startActivity(Intent(panelAction))
        } else {
            activity.startActivity(Intent(fallbackAction))
        }
        result.success(mapOf("status" to "ok", "action" to toolName))
    }

    private fun openSettings(action: String, result: MethodChannel.Result, toolName: String) {
        activity.startActivity(Intent(action))
        result.success(mapOf("status" to "ok", "action" to toolName))
    }
}
