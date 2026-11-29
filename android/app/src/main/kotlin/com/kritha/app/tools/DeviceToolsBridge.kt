package com.kritha.app.tools

import android.Manifest
import android.app.Activity
import android.app.NotificationManager
import android.app.admin.DevicePolicyManager
import android.bluetooth.BluetoothManager
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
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
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

// Executes deterministic Android device tools, requesting runtime permissions
// immediately when required and returning human-readable tool_response strings.
class DeviceToolsBridge(
    private val messenger: BinaryMessenger,
    private val activity: Activity,
) : MethodChannel.MethodCallHandler {

    companion object {
        const val CHANNEL = "com.kritha/device_tools"
        private const val PERMISSION_REQUEST_CODE = 4401
    }

    private var torchEnabled = false
    private var pendingPermissionCall: MethodCall? = null
    private var pendingPermissionResult: MethodChannel.Result? = null
    private var pendingPermissionLabel: String = "requested"

    fun register() {
        MethodChannel(messenger, CHANNEL).setMethodCallHandler(this)
    }

    fun onRequestPermissionsResult(
        requestCode: Int,
        grantResults: IntArray,
    ): Boolean {
        if (requestCode != PERMISSION_REQUEST_CODE) return false
        val call = pendingPermissionCall
        val result = pendingPermissionResult
        val label = pendingPermissionLabel
        pendingPermissionCall = null
        pendingPermissionResult = null
        if (call == null || result == null) return true

        val granted = grantResults.isNotEmpty() &&
            grantResults.all { it == PackageManager.PERMISSION_GRANTED }
        if (granted) {
            onMethodCall(call, result)
        } else {
            result.success(
                mapOf(
                    "status" to "permission_denied",
                    "action" to call.method,
                    "tool_response" to "Please allow $label permission",
                ),
            )
        }
        return true
    }

    private fun ensureRuntimePermission(
        permission: String,
        label: String,
        call: MethodCall,
        result: MethodChannel.Result,
    ): Boolean {
        if (ContextCompat.checkSelfPermission(activity, permission) ==
            PackageManager.PERMISSION_GRANTED
        ) {
            return true
        }
        if (pendingPermissionResult != null) {
            result.success(
                mapOf(
                    "status" to "permission_denied",
                    "action" to call.method,
                    "tool_response" to "Please allow $label permission",
                ),
            )
            return false
        }
        pendingPermissionCall = call
        pendingPermissionResult = result
        pendingPermissionLabel = label
        ActivityCompat.requestPermissions(
            activity,
            arrayOf(permission),
            PERMISSION_REQUEST_CODE,
        )
        return false
    }

    private fun ensureWriteSettings(
        call: MethodCall,
        result: MethodChannel.Result,
    ): Boolean {
        if (Settings.System.canWrite(activity)) return true
        val intent = Intent(
            Settings.ACTION_MANAGE_WRITE_SETTINGS,
            Uri.parse("package:${activity.packageName}"),
        )
        activity.startActivity(intent)
        result.success(
            mapOf(
                "status" to "permission_denied",
                "action" to call.method,
                "tool_response" to "Please allow Modify System Settings permission",
            ),
        )
        return false
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        try {
            when (call.method) {
                "toggle_flashlight" -> handleFlashlight(call, result)
                "toggle_wifi" -> openPanelOrSettings(
                    Settings.Panel.ACTION_WIFI,
                    Settings.ACTION_WIFI_SETTINGS,
                    result,
                    "toggle_wifi",
                    "Opened Wi-Fi settings",
                )
                "toggle_bluetooth" -> handleBluetooth(call, result)
                "toggle_mobile_data" -> openPanelOrSettings(
                    Settings.Panel.ACTION_INTERNET_CONNECTIVITY,
                    Settings.ACTION_DATA_ROAMING_SETTINGS,
                    result,
                    "toggle_mobile_data",
                    "Opened Mobile Data settings",
                )
                "toggle_airplane_mode" -> openSettings(
                    Settings.ACTION_AIRPLANE_MODE_SETTINGS,
                    result,
                    "toggle_airplane_mode",
                    "Opened Airplane Mode settings",
                )
                "toggle_dnd" -> handleDnd(call, result)
                "toggle_battery_saver" -> openSettings(
                    Settings.ACTION_BATTERY_SAVER_SETTINGS,
                    result,
                    "toggle_battery_saver",
                    "Opened Battery Saver settings",
                )
                "toggle_nfc" -> openPanelOrSettings(
                    Settings.Panel.ACTION_NFC,
                    Settings.ACTION_NFC_SETTINGS,
                    result,
                    "toggle_nfc",
                    "Opened NFC settings",
                )
                "toggle_hotspot" -> openSettings(
                    "android.settings.TETHER_SETTINGS",
                    result,
                    "toggle_hotspot",
                    "Opened Hotspot settings",
                )
                "toggle_location" -> openSettings(
                    Settings.ACTION_LOCATION_SOURCE_SETTINGS,
                    result,
                    "toggle_location",
                    "Opened Location settings",
                )
                "toggle_auto_rotate" -> handleAutoRotate(call, result)
                "toggle_dark_mode" -> openSettings(
                    Settings.ACTION_DISPLAY_SETTINGS,
                    result,
                    "toggle_dark_mode",
                    "Opened Display settings",
                )
                "set_volume" -> handleVolume(call, result)
                "mute_audio" -> handleMute(call, result)
                "set_brightness" -> handleBrightness(call, result)
                "set_screen_timeout" -> handleScreenTimeout(call, result)
                "set_alarm" -> handleSetAlarm(call, result)
                "show_alarms" -> handleShowAlarms(result)
                "set_timer" -> handleSetTimer(call, result)
                "control_stopwatch" -> openSettings(
                    AlarmClock.ACTION_SHOW_ALARMS,
                    result,
                    "control_stopwatch",
                    "Opened Stopwatch",
                )
                "take_photo" -> handleTakePhoto(call, result)
                "take_screenshot" -> handleTakeScreenshot(result)
                "lock_screen" -> handleLockScreen(result)
                "power_menu_action" -> openSettings(
                    Settings.ACTION_ACCESSIBILITY_SETTINGS,
                    result,
                    "power_menu_action",
                    "Please allow Accessibility permission",
                )
                "get_battery_status" -> handleBatteryStatus(result)
                "get_storage_status" -> handleStorageStatus(result)
                "launch_app" -> handleLaunchApp(call, result)
                "open_url" -> handleOpenUrl(call, result)
                "control_media_playback" -> handleMediaPlayback(call, result)
                "google_play_store" -> handlePlayStore(call, result)
                "open_settings_page" -> handleSettingsPage(call, result)
                "make_phone_call" -> handlePhoneCall(call, result)
                else -> result.success(
                    mapOf(
                        "status" to "error",
                        "action" to call.method,
                        "error" to "not_implemented",
                        "tool_response" to "Tool \"${call.method}\" is not implemented on this device: no native integration or plugin is configured.",
                    ),
                )
            }
        } catch (e: SecurityException) {
            result.success(
                mapOf(
                    "status" to "permission_denied",
                    "action" to call.method,
                    "tool_response" to "Please allow required system permission",
                ),
            )
        } catch (e: android.content.ActivityNotFoundException) {
            result.success(
                mapOf(
                    "status" to "error",
                    "action" to call.method,
                    "error" to (e.message ?: "Activity not found"),
                    "tool_response" to "No app or settings screen found on this device to handle ${call.method}.",
                ),
            )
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
            result.success(
                mapOf(
                    "status" to "unavailable",
                    "action" to "toggle_flashlight",
                    "tool_response" to "Flashlight is not available on this device",
                ),
            )
            return
        }
        val next = when (state) {
            "on" -> true
            "off" -> false
            else -> !torchEnabled
        }
        cameraManager.setTorchMode(cameraId, next)
        torchEnabled = next
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "toggle_flashlight",
                "state" to if (next) "on" else "off",
                "tool_response" to if (next) "Turned on Torch" else "Turned off Torch",
            ),
        )
    }

    private fun handleBluetooth(call: MethodCall, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            if (!ensureRuntimePermission(
                    Manifest.permission.BLUETOOTH_CONNECT,
                    "Bluetooth",
                    call,
                    result,
                )
            ) {
                return
            }
        }
        val manager = activity.getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager
        val adapter = manager?.adapter
        val enabled = adapter?.isEnabled == true
        openSettings(
            Settings.ACTION_BLUETOOTH_SETTINGS,
            result,
            "toggle_bluetooth",
            if (enabled) "Opened Bluetooth settings (currently on)" else "Opened Bluetooth settings",
        )
    }

    private fun handleDnd(call: MethodCall, result: MethodChannel.Result) {
        val nm = activity.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (!nm.isNotificationPolicyAccessGranted) {
            activity.startActivity(Intent(Settings.ACTION_NOTIFICATION_POLICY_ACCESS_SETTINGS))
            result.success(
                mapOf(
                    "status" to "permission_denied",
                    "action" to "toggle_dnd",
                    "tool_response" to "Please allow Do Not Disturb permission",
                ),
            )
            return
        }
        val state = call.argument<String>("state") ?: "toggle"
        val currentlyOn = nm.currentInterruptionFilter != NotificationManager.INTERRUPTION_FILTER_ALL
        val nextOn = when (state) {
            "on" -> true
            "off" -> false
            else -> !currentlyOn
        }
        nm.setInterruptionFilter(
            if (nextOn) {
                NotificationManager.INTERRUPTION_FILTER_PRIORITY
            } else {
                NotificationManager.INTERRUPTION_FILTER_ALL
            },
        )
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "toggle_dnd",
                "state" to if (nextOn) "on" else "off",
                "tool_response" to if (nextOn) "Turned on Do Not Disturb" else "Turned off Do Not Disturb",
            ),
        )
    }

    private fun handleAutoRotate(call: MethodCall, result: MethodChannel.Result) {
        if (!ensureWriteSettings(call, result)) return
        val current = Settings.System.getInt(
            activity.contentResolver,
            Settings.System.ACCELEROMETER_ROTATION,
            0,
        ) == 1
        val enabledArg = call.argument<Boolean>("enabled")
        val state = call.argument<String>("state")
        val next = enabledArg ?: when (state) {
            "on" -> true
            "off" -> false
            else -> !current
        }
        Settings.System.putInt(
            activity.contentResolver,
            Settings.System.ACCELEROMETER_ROTATION,
            if (next) 1 else 0,
        )
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "toggle_auto_rotate",
                "state" to if (next) "on" else "off",
                "enabled" to next,
                "tool_response" to if (next) "Turned on Auto-Rotate" else "Turned off Auto-Rotate",
            ),
        )
    }

    private fun handleBrightness(call: MethodCall, result: MethodChannel.Result) {
        if (!ensureWriteSettings(call, result)) return
        val adaptiveAuto = call.argument<Boolean>("adaptive_auto")
        if (adaptiveAuto == true) {
            Settings.System.putInt(
                activity.contentResolver,
                Settings.System.SCREEN_BRIGHTNESS_MODE,
                Settings.System.SCREEN_BRIGHTNESS_MODE_AUTOMATIC,
            )
            result.success(
                mapOf(
                    "status" to "ok",
                    "action" to "set_brightness",
                    "adaptive_auto" to true,
                    "tool_response" to "Enabled adaptive brightness",
                ),
            )
            return
        }
        val level = (call.argument<Number>("level_percent")?.toInt()
            ?: call.argument<Number>("level")?.toInt()
            ?: 50).coerceIn(0, 100)
        val value = (level * 255 / 100.0).toInt().coerceIn(1, 255)
        Settings.System.putInt(
            activity.contentResolver,
            Settings.System.SCREEN_BRIGHTNESS_MODE,
            Settings.System.SCREEN_BRIGHTNESS_MODE_MANUAL,
        )
        Settings.System.putInt(
            activity.contentResolver,
            Settings.System.SCREEN_BRIGHTNESS,
            value,
        )
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "set_brightness",
                "level_percent" to level,
                "tool_response" to "Brightness set to $level%",
            ),
        )
    }

    private fun handleScreenTimeout(call: MethodCall, result: MethodChannel.Result) {
        if (!ensureWriteSettings(call, result)) return
        val seconds = (call.argument<Number>("timeout_seconds")?.toInt()
            ?: call.argument<Number>("seconds")?.toInt()
            ?: 60).coerceIn(15, 1800)
        Settings.System.putInt(
            activity.contentResolver,
            Settings.System.SCREEN_OFF_TIMEOUT,
            seconds * 1000,
        )
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "set_screen_timeout",
                "timeout_seconds" to seconds,
                "tool_response" to "Screen timeout set to ${seconds}s",
            ),
        )
    }

    private fun handleVolume(call: MethodCall, result: MethodChannel.Result) {
        val audio = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val stream = when (call.argument<String>("stream")) {
            "ring" -> AudioManager.STREAM_RING
            "alarm" -> AudioManager.STREAM_ALARM
            "notification" -> AudioManager.STREAM_NOTIFICATION
            "call" -> AudioManager.STREAM_VOICE_CALL
            else -> AudioManager.STREAM_MUSIC
        }
        val level = call.argument<Number>("level_percent")?.toInt()
            ?: call.argument<Number>("level")?.toInt()
        val deltaPercent = call.argument<Number>("delta_percent")?.toInt()
        val direction = call.argument<String>("direction")
        val max = audio.getStreamMaxVolume(stream)
        val currentBefore = audio.getStreamVolume(stream)
        if (level != null) {
            val clamped = ((level.coerceIn(0, 100) / 100.0) * max).toInt()
            audio.setStreamVolume(stream, clamped, AudioManager.FLAG_SHOW_UI)
        } else if (deltaPercent != null) {
            val curPct = if (max > 0) ((currentBefore * 100.0) / max).toInt() else 0
            val targetPct = (curPct + deltaPercent).coerceIn(0, 100)
            val clamped = ((targetPct / 100.0) * max).toInt()
            audio.setStreamVolume(stream, clamped, AudioManager.FLAG_SHOW_UI)
        } else if (direction == "up") {
            audio.adjustStreamVolume(stream, AudioManager.ADJUST_RAISE, AudioManager.FLAG_SHOW_UI)
        } else if (direction == "down") {
            audio.adjustStreamVolume(stream, AudioManager.ADJUST_LOWER, AudioManager.FLAG_SHOW_UI)
        }
        val current = audio.getStreamVolume(stream)
        val pct = if (max > 0) ((current * 100.0) / max).toInt() else 0
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "set_volume",
                "current" to current,
                "max" to max,
                "level_percent" to pct,
                "tool_response" to "Volume set to $pct%",
            ),
        )
    }

    private fun handleMute(call: MethodCall, result: MethodChannel.Result) {
        val audio = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val action = call.argument<String>("action")
            ?: if (call.argument<Boolean>("mute") == false) "unmute" else "mute"
        val streamArg = call.argument<String>("stream") ?: "all"
        if (action == "vibrate") {
            audio.ringerMode = AudioManager.RINGER_MODE_VIBRATE
            result.success(
                mapOf(
                    "status" to "ok",
                    "action" to "mute_audio",
                    "mode" to "vibrate",
                    "tool_response" to "Switched phone to vibrate mode",
                ),
            )
            return
        }
        val mute = action != "unmute"
        val direction = if (mute) AudioManager.ADJUST_MUTE else AudioManager.ADJUST_UNMUTE
        if (streamArg == "ring" || streamArg == "all") {
            audio.adjustStreamVolume(AudioManager.STREAM_RING, direction, AudioManager.FLAG_SHOW_UI)
        }
        if (streamArg == "media" || streamArg == "all") {
            audio.adjustStreamVolume(AudioManager.STREAM_MUSIC, direction, AudioManager.FLAG_SHOW_UI)
        }
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "mute_audio",
                "muted" to mute,
                "stream" to streamArg,
                "tool_response" to if (mute) "Muted audio" else "Unmuted audio",
            ),
        )
    }

    private fun handleSetAlarm(call: MethodCall, result: MethodChannel.Result) {
        val hour = call.argument<Number>("hour")?.toInt()
        val minute = call.argument<Number>("minute")?.toInt() ?: 0
        val days = call.argument<List<*>>("days_of_week")?.mapNotNull { (it as? Number)?.toInt() }
        val vibrate = call.argument<Boolean>("vibrate")
        val intent = Intent(AlarmClock.ACTION_SET_ALARM).apply {
            hour?.let { putExtra(AlarmClock.EXTRA_HOUR, it) }
            putExtra(AlarmClock.EXTRA_MINUTES, minute)
            call.argument<String>("label")?.let { putExtra(AlarmClock.EXTRA_MESSAGE, it) }
            if (days != null && days.isNotEmpty()) {
                putIntegerArrayListExtra(AlarmClock.EXTRA_DAYS, ArrayList(days))
            }
            if (vibrate != null) {
                putExtra(AlarmClock.EXTRA_VIBRATE, vibrate)
            }
            putExtra(AlarmClock.EXTRA_SKIP_UI, true)
        }
        activity.startActivity(intent)
        val formattedTime = if (hour != null) {
            "${hour.toString().padLeftZero()}:${minute.toString().padLeftZero()}"
        } else {
            "requested time"
        }
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "set_alarm",
                "tool_response" to "Alarm set for $formattedTime",
            ),
        )
    }

    private fun handleShowAlarms(result: MethodChannel.Result) {
        activity.startActivity(Intent(AlarmClock.ACTION_SHOW_ALARMS))
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "show_alarms",
                "tool_response" to "Showing alarms",
            ),
        )
    }

    private fun handleSetTimer(call: MethodCall, result: MethodChannel.Result) {
        val seconds = call.argument<Number>("duration_seconds")?.toInt() ?: 60
        val skipUi = call.argument<Boolean>("skip_ui") ?: true
        val intent = Intent(AlarmClock.ACTION_SET_TIMER).apply {
            putExtra(AlarmClock.EXTRA_LENGTH, seconds)
            call.argument<String>("label")?.let { putExtra(AlarmClock.EXTRA_MESSAGE, it) }
            putExtra(AlarmClock.EXTRA_SKIP_UI, skipUi)
        }
        activity.startActivity(intent)
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "set_timer",
                "duration_seconds" to seconds,
                "tool_response" to "Timer set for ${seconds}s",
            ),
        )
    }

    private fun handleTakePhoto(call: MethodCall, result: MethodChannel.Result) {
        if (!ensureRuntimePermission(Manifest.permission.CAMERA, "Camera", call, result)) {
            return
        }
        val facing = call.argument<String>("camera_facing")
        val intent = Intent(MediaStore.INTENT_ACTION_STILL_IMAGE_CAMERA).apply {
            if (facing == "front") {
                putExtra("android.intent.extras.CAMERA_FACING", 1)
                putExtra("android.intent.extras.LENS_FACING_FRONT", 1)
                putExtra("android.intent.extra.USE_FRONT_CAMERA", true)
            }
        }
        activity.startActivity(intent)
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "take_photo",
                "camera_facing" to (facing ?: "rear"),
                "tool_response" to "Opened Camera",
            ),
        )
    }

    private fun handleTakeScreenshot(result: MethodChannel.Result) {
        activity.startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
        result.success(
            mapOf(
                "status" to "permission_denied",
                "action" to "take_screenshot",
                "tool_response" to "Please allow Accessibility permission",
            ),
        )
    }

    private fun handleLockScreen(result: MethodChannel.Result) {
        val dpm = activity.getSystemService(Context.DEVICE_POLICY_SERVICE) as? DevicePolicyManager
        try {
            dpm?.lockNow()
            result.success(
                mapOf(
                    "status" to "ok",
                    "action" to "lock_screen",
                    "tool_response" to "Locked screen",
                ),
            )
        } catch (_: SecurityException) {
            activity.startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS))
            result.success(
                mapOf(
                    "status" to "permission_denied",
                    "action" to "lock_screen",
                    "tool_response" to "Please allow Device Admin permission",
                ),
            )
        }
    }

    private fun handleBatteryStatus(result: MethodChannel.Result) {
        val bm = activity.getSystemService(Context.BATTERY_SERVICE) as BatteryManager
        val level = bm.getIntProperty(BatteryManager.BATTERY_PROPERTY_CAPACITY)
        val charging = bm.isCharging
        val suffix = if (charging) " (charging)" else ""
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "get_battery_status",
                "percentage" to level,
                "is_charging" to charging,
                "tool_response" to "Battery is at $level%$suffix",
            ),
        )
    }

    private fun handleStorageStatus(result: MethodChannel.Result) {
        val stat = StatFs(Environment.getDataDirectory().path)
        val totalBytes = stat.blockCountLong * stat.blockSizeLong
        val freeBytes = stat.availableBlocksLong * stat.blockSizeLong
        val totalGb = String.format("%.2f", totalBytes / (1024.0 * 1024.0 * 1024.0))
        val freeGb = String.format("%.2f", freeBytes / (1024.0 * 1024.0 * 1024.0))
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "get_storage_status",
                "total_gb" to totalGb,
                "free_gb" to freeGb,
                "tool_response" to "$freeGb GB free of $totalGb GB",
            ),
        )
    }

    private fun handleLaunchApp(call: MethodCall, result: MethodChannel.Result) {
        val query = (call.argument<String>("app_name")
            ?: call.argument<String>("package_name")
            ?: "").trim()
        val pm = activity.packageManager
        val direct = pm.getLaunchIntentForPackage(query)
        if (direct != null) {
            activity.startActivity(direct)
            result.success(
                mapOf(
                    "status" to "ok",
                    "action" to "launch_app",
                    "target" to query,
                    "tool_response" to "Opening $query",
                ),
            )
            return
        }

        val launcherIntent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_LAUNCHER)
        val candidates = pm.queryIntentActivities(launcherIntent, 0)
        val lower = query.lowercase()
        val match = candidates.firstOrNull { info ->
            val label = info.loadLabel(pm).toString().lowercase()
            label == lower || label.contains(lower)
        }
        if (match != null) {
            val launchIntent = pm.getLaunchIntentForPackage(match.activityInfo.packageName)
            if (launchIntent != null) {
                val label = match.loadLabel(pm).toString()
                activity.startActivity(launchIntent)
                result.success(
                    mapOf(
                        "status" to "ok",
                        "action" to "launch_app",
                        "target" to label,
                        "tool_response" to "Opening $label",
                    ),
                )
                return
            }
        }

        result.success(
            mapOf(
                "status" to "not_found",
                "action" to "launch_app",
                "target" to query,
                "tool_response" to "Could not find $query",
            ),
        )
    }

    private fun handleOpenUrl(call: MethodCall, result: MethodChannel.Result) {
        val url = call.argument<String>("url") ?: ""
        val intent = Intent(Intent.ACTION_VIEW, Uri.parse(url))
        activity.startActivity(intent)
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "open_url",
                "url" to url,
                "tool_response" to "Opening $url",
            ),
        )
    }

    private fun handleMediaPlayback(call: MethodCall, result: MethodChannel.Result) {
        val audio = activity.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val command = call.argument<String>("command")
            ?: call.argument<String>("action")
            ?: "toggle_play_pause"
        val keyCode = when (command) {
            "play" -> KeyEvent.KEYCODE_MEDIA_PLAY
            "pause" -> KeyEvent.KEYCODE_MEDIA_PAUSE
            "next" -> KeyEvent.KEYCODE_MEDIA_NEXT
            "previous" -> KeyEvent.KEYCODE_MEDIA_PREVIOUS
            "replay" -> KeyEvent.KEYCODE_MEDIA_REWIND
            "stop" -> KeyEvent.KEYCODE_MEDIA_STOP
            else -> KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE
        }
        audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
        audio.dispatchMediaKeyEvent(KeyEvent(KeyEvent.ACTION_UP, keyCode))
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "control_media_playback",
                "command" to command,
                "tool_response" to "Media: $command",
            ),
        )
    }

    private fun handlePlayStore(call: MethodCall, result: MethodChannel.Result) {
        val packageName = (call.argument<String>("package_name") ?: "").trim()
        val query = (call.argument<String>("query") ?: "").trim()
        val uri = when {
            packageName.isNotEmpty() -> Uri.parse("market://details?id=${Uri.encode(packageName)}")
            query.isNotEmpty() -> Uri.parse("market://search?q=${Uri.encode(query)}")
            else -> Uri.parse("https://play.google.com/store")
        }
        activity.startActivity(Intent(Intent.ACTION_VIEW, uri))
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "google_play_store",
                if (packageName.isNotEmpty()) "package_name" to packageName else "query" to query,
                "tool_response" to when {
                    packageName.isNotEmpty() -> "Opening $packageName on Google Play Store"
                    query.isNotEmpty() -> "Searching Play Store for $query"
                    else -> "Opening Google Play Store"
                },
            ),
        )
    }

    private fun handlePhoneCall(call: MethodCall, result: MethodChannel.Result) {
        if (!ensureRuntimePermission(Manifest.permission.CALL_PHONE, "Phone", call, result)) {
            return
        }
        val target = (call.argument<String>("phone_number")
            ?: call.argument<String>("contact_name")
            ?: call.argument<String>("name")
            ?: "").trim()
        if (target.isEmpty()) {
            result.success(
                mapOf(
                    "status" to "error",
                    "action" to "make_phone_call",
                    "error" to "Missing phone number or contact name",
                    "tool_response" to "Cannot place call: no contact name or phone number was provided.",
                ),
            )
            return
        }
        val intent = Intent(Intent.ACTION_CALL, Uri.parse("tel:${Uri.encode(target)}"))
        activity.startActivity(intent)
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "make_phone_call",
                "target" to target,
                "tool_response" to "Calling $target",
            ),
        )
    }

    private fun handleSettingsPage(call: MethodCall, result: MethodChannel.Result) {
        val section = (call.argument<String>("section")
            ?: call.argument<String>("page")
            ?: "main").trim()
        val action = when (section.lowercase()) {
            "wifi" -> Settings.ACTION_WIFI_SETTINGS
            "bluetooth" -> Settings.ACTION_BLUETOOTH_SETTINGS
            "display" -> Settings.ACTION_DISPLAY_SETTINGS
            "sound" -> Settings.ACTION_SOUND_SETTINGS
            "battery" -> Settings.ACTION_BATTERY_SAVER_SETTINGS
            "storage" -> Settings.ACTION_INTERNAL_STORAGE_SETTINGS
            "location" -> Settings.ACTION_LOCATION_SOURCE_SETTINGS
            "apps" -> Settings.ACTION_APPLICATION_SETTINGS
            "security" -> Settings.ACTION_SECURITY_SETTINGS
            "accessibility" -> Settings.ACTION_ACCESSIBILITY_SETTINGS
            "developer" -> Settings.ACTION_APPLICATION_DEVELOPMENT_SETTINGS
            else -> Settings.ACTION_SETTINGS
        }
        val label = if (section.isEmpty() || section == "main") "system" else section
        openSettings(action, result, "open_settings_page", "Opened $label settings")
    }

    private fun openPanelOrSettings(
        panelAction: String,
        fallbackAction: String,
        result: MethodChannel.Result,
        toolName: String,
        toolResponse: String,
    ) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            activity.startActivity(Intent(panelAction))
        } else {
            activity.startActivity(Intent(fallbackAction))
        }
        result.success(
            mapOf(
                "status" to "ok",
                "action" to toolName,
                "tool_response" to toolResponse,
            ),
        )
    }

    private fun openSettings(
        action: String,
        result: MethodChannel.Result,
        toolName: String,
        toolResponse: String,
    ) {
        activity.startActivity(Intent(action))
        result.success(
            mapOf(
                "status" to "ok",
                "action" to toolName,
                "tool_response" to toolResponse,
            ),
        )
    }

    private fun String.padLeftZero(): String = if (length < 2) "0$this" else this
}
