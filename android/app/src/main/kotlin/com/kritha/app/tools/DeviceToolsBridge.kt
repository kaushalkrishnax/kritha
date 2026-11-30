package com.kritha.app.tools

import android.Manifest
import android.accessibilityservice.AccessibilityService
import android.app.Activity
import android.app.NotificationManager
import android.app.SearchManager
import android.app.admin.DevicePolicyManager
import android.bluetooth.BluetoothManager
import android.content.ContentUris
import android.content.ContentValues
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
import android.provider.CalendarContract
import android.provider.CallLog
import android.provider.ContactsContract
import android.provider.MediaStore
import android.provider.Settings
import android.telephony.SmsManager
import android.view.KeyEvent
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import com.kritha.app.accessibility.KrithaAccessibilityService
import com.kritha.app.notifications.KrithaNotificationListenerService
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
                "dismiss_or_delete_alarm" -> handleDismissOrSnoozeAlarm(call, result)
                "set_timer" -> handleSetTimer(call, result)
                "manage_timer" -> handleManageTimer(call, result)
                "control_stopwatch" -> openSettings(
                    AlarmClock.ACTION_SHOW_ALARMS,
                    result,
                    "control_stopwatch",
                    "Opened Stopwatch",
                )
                "take_photo" -> handleTakePhoto(call, result)
                "take_screenshot" -> handleTakeScreenshot(result)
                "lock_screen" -> handleLockScreen(result)
                "power_menu_action" -> handlePowerMenuAction(result)
                "get_battery_status" -> handleBatteryStatus(result)
                "get_storage_status" -> handleStorageStatus(result)
                "launch_app" -> handleLaunchApp(call, result)
                "open_url" -> handleOpenUrl(call, result)
                "control_media_playback" -> handleMediaPlayback(call, result)
                "play_music_media" -> handlePlayMusicMedia(call, result)
                "google_play_store" -> handlePlayStore(call, result)
                "open_settings_page" -> handleSettingsPage(call, result)
                "make_phone_call" -> handlePhoneCall(call, result)
                "get_call_logs" -> handleGetCallLogs(call, result)
                "send_sms" -> handleSendSms(call, result)
                "send_whatsapp_message" -> handleSendWhatsAppMessage(call, result)
                "make_whatsapp_call" -> handleMakeWhatsAppCall(call, result)
                "read_notifications" -> handleReadNotifications(call, result)
                "reply_notification" -> handleReplyNotification(call, result)
                "screen_ui_automation" -> handleScreenUiAutomation(call, result)
                "calendar_manage_events" -> handleCalendarManageEvents(call, result)
                "oem_samsung_notes" -> handleOemPackages(
                    call,
                    result,
                    "Samsung Notes",
                    listOf("com.samsung.android.app.notes"),
                )
                "oem_samsung_calendar" -> handleOemCalendar(
                    call,
                    result,
                    "Samsung Calendar",
                    listOf("com.samsung.android.calendar"),
                )
                "oem_samsung_reminder" -> handleOemPackages(
                    call,
                    result,
                    "Samsung Reminder",
                    listOf("com.samsung.android.app.reminder"),
                )
                "oem_samsung_clock" -> handleOemPackages(
                    call,
                    result,
                    "Samsung Clock",
                    listOf("com.sec.android.app.clockpackage"),
                )
                "oem_samsung_gallery" -> handleOemPackages(
                    call,
                    result,
                    "Samsung Gallery",
                    listOf("com.sec.android.gallery3d"),
                )
                "oem_oneplus_notes" -> handleOemPackages(
                    call,
                    result,
                    "OnePlus Notes",
                    listOf("com.oneplus.note", "com.coloros.note"),
                )
                "oem_oppo_notes_calendar" -> handleOemNotesOrCalendar(
                    call,
                    result,
                    "OPPO",
                    notesPackages = listOf("com.coloros.note", "com.heytap.mindspace"),
                    calendarPackages = listOf("com.coloros.calendar", "com.android.calendar"),
                )
                "oem_xiaomi_notes_calendar" -> handleOemNotesOrCalendar(
                    call,
                    result,
                    "Xiaomi",
                    notesPackages = listOf("com.miui.notes"),
                    calendarPackages = listOf("com.xiaomi.calendar", "com.android.calendar"),
                )
                "oem_honor_notes_calendar" -> handleOemNotesOrCalendar(
                    call,
                    result,
                    "HONOR",
                    notesPackages = listOf("com.hihonor.notepad", "com.example.android.notepad"),
                    calendarPackages = listOf("com.hihonor.calendar", "com.android.calendar"),
                )
                "oem_lenovo_tecno_connectors" -> handleOemNotesOrCalendar(
                    call,
                    result,
                    "Lenovo/TECNO",
                    notesPackages = listOf("com.lenovo.notepad", "com.zui.notes"),
                    calendarPackages = listOf("com.transsion.calendar", "com.tecno.calendar"),
                )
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
        val service = KrithaAccessibilityService.instance
        if (service != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
            val ok = service.performGlobal(AccessibilityService.GLOBAL_ACTION_TAKE_SCREENSHOT)
            result.success(
                mapOf(
                    "status" to if (ok) "ok" else "error",
                    "action" to "take_screenshot",
                    "tool_response" to if (ok) "Took screenshot" else "Could not take screenshot",
                ),
            )
            return
        }
        if (KrithaAccessibilityService.isEnabled(activity)) {
            result.success(
                mapOf(
                    "status" to "error",
                    "action" to "take_screenshot",
                    "tool_response" to if (Build.VERSION.SDK_INT < Build.VERSION_CODES.P) {
                        "Taking screenshots via Accessibility requires Android 9 or higher."
                    } else {
                        "Accessibility service is still connecting. Please try again."
                    },
                ),
            )
            return
        }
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
            val service = KrithaAccessibilityService.instance
            if (service != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) {
                val ok = service.performGlobal(AccessibilityService.GLOBAL_ACTION_LOCK_SCREEN)
                if (ok) {
                    result.success(
                        mapOf(
                            "status" to "ok",
                            "action" to "lock_screen",
                            "tool_response" to "Locked screen",
                        ),
                    )
                    return
                }
            }
            activity.startActivity(Intent(Settings.ACTION_SECURITY_SETTINGS))
            result.success(
                mapOf(
                    "status" to "permission_denied",
                    "action" to "lock_screen",
                    "tool_response" to "Please allow Device Admin or Accessibility permission",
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
        val resolvedNumber = if (target.any { it.isLetter() }) {
            resolveContactPhone(target, call, result) ?: return
        } else {
            target
        }
        val intent = Intent(Intent.ACTION_CALL, Uri.parse("tel:${Uri.encode(resolvedNumber)}"))
        activity.startActivity(intent)
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "make_phone_call",
                "target" to target,
                "phone_number" to resolvedNumber,
                "tool_response" to "Calling $target",
            ),
        )
    }

    private fun resolveContactPhone(
        name: String,
        call: MethodCall,
        result: MethodChannel.Result,
    ): String? {
        if (!ensureRuntimePermission(Manifest.permission.READ_CONTACTS, "Contacts", call, result)) {
            return null
        }
        val cursor = activity.contentResolver.query(
            ContactsContract.CommonDataKinds.Phone.CONTENT_URI,
            arrayOf(ContactsContract.CommonDataKinds.Phone.NUMBER),
            "${ContactsContract.CommonDataKinds.Phone.DISPLAY_NAME} LIKE ?",
            arrayOf("%$name%"),
            null,
        )
        cursor?.use {
            if (it.moveToFirst()) {
                val number = it.getString(0)?.trim()
                if (!number.isNullOrEmpty()) return number
            }
        }
        result.success(
            mapOf(
                "status" to "error",
                "action" to call.method,
                "error" to "Contact not found",
                "tool_response" to "No phone number found for contact \"$name\".",
            ),
        )
        return null
    }

    private fun handleDismissOrSnoozeAlarm(call: MethodCall, result: MethodChannel.Result) {
        val action = (call.argument<String>("action") ?: "dismiss").lowercase()
        val intentAction = if (action == "snooze") {
            AlarmClock.ACTION_SNOOZE_ALARM
        } else {
            AlarmClock.ACTION_DISMISS_ALARM
        }
        val intent = Intent(intentAction).apply {
            val mode = when ((call.argument<String>("search_mode") ?: "next_alarm").lowercase()) {
                "by_time" -> AlarmClock.ALARM_SEARCH_MODE_TIME
                "by_label" -> AlarmClock.ALARM_SEARCH_MODE_LABEL
                "all" -> AlarmClock.ALARM_SEARCH_MODE_ALL
                else -> AlarmClock.ALARM_SEARCH_MODE_NEXT
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                putExtra(AlarmClock.EXTRA_ALARM_SEARCH_MODE, mode)
            }
            call.argument<Number>("hour")?.toInt()?.let { putExtra(AlarmClock.EXTRA_HOUR, it) }
            call.argument<Number>("minute")?.toInt()?.let { putExtra(AlarmClock.EXTRA_MINUTES, it) }
            call.argument<String>("label")?.takeIf { it.isNotBlank() }?.let {
                putExtra(AlarmClock.EXTRA_MESSAGE, it)
            }
        }
        activity.startActivity(intent)
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "dismiss_or_delete_alarm",
                "tool_response" to if (action == "snooze") "Snoozed alarm" else "Dismissed alarm",
            ),
        )
    }

    private fun handleManageTimer(call: MethodCall, result: MethodChannel.Result) {
        val action = (call.argument<String>("action") ?: "show").lowercase()
        val intentAction = when (action) {
            "dismiss", "cancel", "stop", "reset" -> {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    AlarmClock.ACTION_DISMISS_TIMER
                } else {
                    AlarmClock.ACTION_SHOW_TIMERS
                }
            }
            else -> AlarmClock.ACTION_SHOW_TIMERS
        }
        activity.startActivity(Intent(intentAction))
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "manage_timer",
                "tool_response" to "Timer action: $action",
            ),
        )
    }

    private fun handlePowerMenuAction(result: MethodChannel.Result) {
        val service = KrithaAccessibilityService.instance
        if (service != null && Build.VERSION.SDK_INT >= Build.VERSION_CODES.LOLLIPOP) {
            val ok = service.performGlobal(AccessibilityService.GLOBAL_ACTION_POWER_DIALOG)
            result.success(
                mapOf(
                    "status" to if (ok) "ok" else "error",
                    "action" to "power_menu_action",
                    "tool_response" to if (ok) "Opened power menu" else "Could not open power menu",
                ),
            )
            return
        }
        openSettings(
            Settings.ACTION_ACCESSIBILITY_SETTINGS,
            result,
            "power_menu_action",
            "Please allow Accessibility permission",
        )
    }

    private fun handlePlayMusicMedia(call: MethodCall, result: MethodChannel.Result) {
        val query = (call.argument<String>("query")
            ?: call.argument<String>("song")
            ?: call.argument<String>("artist")
            ?: "").trim()
        val intent = Intent(MediaStore.INTENT_ACTION_MEDIA_PLAY_FROM_SEARCH).apply {
            putExtra(MediaStore.EXTRA_MEDIA_FOCUS, "vnd.android.cursor.item/*")
            if (query.isNotEmpty()) {
                putExtra(SearchManager.QUERY, query)
            }
        }
        activity.startActivity(intent)
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "play_music_media",
                "query" to query,
                "tool_response" to if (query.isNotEmpty()) "Playing \"$query\"" else "Opened media player",
            ),
        )
    }

    private fun handleGetCallLogs(call: MethodCall, result: MethodChannel.Result) {
        if (!ensureRuntimePermission(Manifest.permission.READ_CALL_LOG, "Call Logs", call, result)) {
            return
        }
        val filter = (call.argument<String>("filter") ?: "all").lowercase()
        val limit = (call.argument<Number>("limit")?.toInt() ?: 10).coerceIn(1, 50)
        val selection = when (filter) {
            "missed" -> "${CallLog.Calls.TYPE} = ${CallLog.Calls.MISSED_TYPE}"
            "incoming" -> "${CallLog.Calls.TYPE} = ${CallLog.Calls.INCOMING_TYPE}"
            "outgoing" -> "${CallLog.Calls.TYPE} = ${CallLog.Calls.OUTGOING_TYPE}"
            else -> null
        }
        val entries = mutableListOf<Map<String, Any?>>()
        val cursor = activity.contentResolver.query(
            CallLog.Calls.CONTENT_URI,
            arrayOf(
                CallLog.Calls.CACHED_NAME,
                CallLog.Calls.NUMBER,
                CallLog.Calls.TYPE,
                CallLog.Calls.DATE,
                CallLog.Calls.DURATION,
            ),
            selection,
            null,
            "${CallLog.Calls.DATE} DESC",
        )
        cursor?.use {
            while (it.moveToNext() && entries.size < limit) {
                val name = it.getString(0) ?: ""
                val number = it.getString(1) ?: ""
                val typeInt = it.getInt(2)
                val type = when (typeInt) {
                    CallLog.Calls.MISSED_TYPE -> "missed"
                    CallLog.Calls.INCOMING_TYPE -> "incoming"
                    CallLog.Calls.OUTGOING_TYPE -> "outgoing"
                    else -> "other"
                }
                entries.add(
                    mapOf(
                        "name" to name,
                        "number" to number,
                        "type" to type,
                        "date_ms" to it.getLong(3),
                        "duration_sec" to it.getLong(4),
                    ),
                )
            }
        }
        val summary = if (entries.isEmpty()) {
            "No $filter calls found."
        } else {
            entries.take(5).joinToString("; ") { entry ->
                val who = (entry["name"] as String).ifBlank { entry["number"] as String }
                "$who (${entry["type"]})"
            }
        }
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "get_call_logs",
                "calls" to entries,
                "tool_response" to summary,
            ),
        )
    }

    private fun handleSendSms(call: MethodCall, result: MethodChannel.Result) {
        if (!ensureRuntimePermission(Manifest.permission.SEND_SMS, "SMS", call, result)) {
            return
        }
        val body = (call.argument<String>("body") ?: call.argument<String>("message") ?: "").trim()
        val rawNumber = (call.argument<String>("phone_number") ?: "").trim()
        val recipientName = (call.argument<String>("recipient_name") ?: "").trim()
        if (body.isEmpty()) {
            result.success(
                mapOf(
                    "status" to "error",
                    "action" to "send_sms",
                    "error" to "Empty SMS body",
                    "tool_response" to "Cannot send SMS: message body is empty.",
                ),
            )
            return
        }
        val number = when {
            rawNumber.isNotEmpty() -> rawNumber
            recipientName.isNotEmpty() -> resolveContactPhone(recipientName, call, result) ?: return
            else -> {
                result.success(
                    mapOf(
                        "status" to "error",
                        "action" to "send_sms",
                        "error" to "Missing recipient",
                        "tool_response" to "Cannot send SMS: no recipient or phone number provided.",
                    ),
                )
                return
            }
        }
        val sentDirect = runCatching {
            val smsManager = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                activity.getSystemService(SmsManager::class.java)
            } else {
                @Suppress("DEPRECATION")
                SmsManager.getDefault()
            }
            val parts = smsManager.divideMessage(body)
            smsManager.sendMultipartTextMessage(number, null, parts, null, null)
            true
        }.getOrDefault(false)
        if (!sentDirect) {
            val intent = Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:${Uri.encode(number)}")).apply {
                putExtra("sms_body", body)
            }
            activity.startActivity(intent)
        }
        val label = recipientName.ifBlank { number }
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "send_sms",
                "recipient" to label,
                "tool_response" to if (sentDirect) "Sent SMS to $label" else "Opened SMS composer for $label",
            ),
        )
    }

    private fun handleSendWhatsAppMessage(call: MethodCall, result: MethodChannel.Result) {
        val message = (call.argument<String>("message") ?: call.argument<String>("body") ?: "").trim()
        val rawNumber = (call.argument<String>("phone_number") ?: "").trim()
        val recipientName = (call.argument<String>("recipient_name") ?: "").trim()
        val pkg = listOf("com.whatsapp", "com.whatsapp.w4b").firstOrNull { isPackageInstalled(it) }
        if (pkg == null) {
            result.success(
                mapOf(
                    "status" to "unavailable",
                    "action" to "send_whatsapp_message",
                    "tool_response" to "WhatsApp is not installed on this device.",
                ),
            )
            return
        }
        val number = when {
            rawNumber.isNotEmpty() -> rawNumber
            recipientName.isNotEmpty() -> resolveContactPhone(recipientName, call, result) ?: return
            else -> ""
        }
        val digits = number.filter { it.isDigit() }
        if (digits.isNotEmpty()) {
            val uri = Uri.parse("https://wa.me/$digits?text=${Uri.encode(message)}")
            activity.startActivity(Intent(Intent.ACTION_VIEW, uri).apply { setPackage(pkg) })
        } else {
            val intent = Intent(Intent.ACTION_SEND).apply {
                type = "text/plain"
                setPackage(pkg)
                putExtra(Intent.EXTRA_TEXT, message)
            }
            activity.startActivity(intent)
        }
        val target = recipientName.ifBlank { number.ifBlank { "WhatsApp" } }
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "send_whatsapp_message",
                "tool_response" to "Opened WhatsApp message for $target",
            ),
        )
    }

    private fun handleMakeWhatsAppCall(call: MethodCall, result: MethodChannel.Result) {
        val recipientName = (call.argument<String>("recipient_name") ?: "").trim()
        val callType = (call.argument<String>("call_type") ?: "audio").lowercase()
        val pkg = listOf("com.whatsapp", "com.whatsapp.w4b").firstOrNull { isPackageInstalled(it) }
        if (pkg == null) {
            result.success(
                mapOf(
                    "status" to "unavailable",
                    "action" to "make_whatsapp_call",
                    "tool_response" to "WhatsApp is not installed on this device.",
                ),
            )
            return
        }
        if (!ensureRuntimePermission(Manifest.permission.READ_CONTACTS, "Contacts", call, result)) {
            return
        }
        val mime = if (callType == "video") {
            "vnd.android.cursor.item/vnd.com.whatsapp.video.call"
        } else {
            "vnd.android.cursor.item/vnd.com.whatsapp.voip.call"
        }
        var dataId: Long? = null
        val cursor = activity.contentResolver.query(
            ContactsContract.Data.CONTENT_URI,
            arrayOf(ContactsContract.Data._ID),
            "${ContactsContract.Data.MIMETYPE} = ? AND ${ContactsContract.Data.DISPLAY_NAME} LIKE ?",
            arrayOf(mime, "%$recipientName%"),
            null,
        )
        cursor?.use {
            if (it.moveToFirst()) dataId = it.getLong(0)
        }
        if (dataId != null) {
            val dataUri = ContentUris.withAppendedId(ContactsContract.Data.CONTENT_URI, dataId!!)
            val intent = Intent(Intent.ACTION_VIEW).apply {
                setDataAndType(dataUri, mime)
                setPackage(pkg)
            }
            activity.startActivity(intent)
            result.success(
                mapOf(
                    "status" to "ok",
                    "action" to "make_whatsapp_call",
                    "tool_response" to "Starting WhatsApp $callType call with $recipientName",
                ),
            )
        } else {
            val fallback = activity.packageManager.getLaunchIntentForPackage(pkg)
            if (fallback != null) activity.startActivity(fallback)
            result.success(
                mapOf(
                    "status" to "ok",
                    "action" to "make_whatsapp_call",
                    "tool_response" to "Opened WhatsApp (no direct VoIP contact entry found for $recipientName)",
                ),
            )
        }
    }

    private fun handleReadNotifications(call: MethodCall, result: MethodChannel.Result) {
        val service = KrithaNotificationListenerService.instance
        if (service == null) {
            if (!KrithaNotificationListenerService.isEnabled(activity)) {
                activity.startActivity(
                    Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    },
                )
                result.success(
                    mapOf(
                        "status" to "permission_denied",
                        "action" to "read_notifications",
                        "tool_response" to "Please allow Notification Access permission",
                    ),
                )
                return
            }
            result.success(
                mapOf(
                    "status" to "ok",
                    "action" to "read_notifications",
                    "notifications" to emptyList<Map<String, Any?>>(),
                    "tool_response" to "No active notifications.",
                ),
            )
            return
        }
        val appFilter = (call.argument<String>("app_filter") ?: "").trim()
        val limit = (call.argument<Number>("limit")?.toInt() ?: 10).coerceIn(1, 25)
        val items = service.readActiveNotifications(limit).filter { item ->
            appFilter.isEmpty() ||
                (item["package"] as? String)?.contains(appFilter, ignoreCase = true) == true ||
                (item["title"] as? String)?.contains(appFilter, ignoreCase = true) == true
        }
        val summary = if (items.isEmpty()) {
            "No matching active notifications."
        } else {
            items.take(5).joinToString("; ") { "${it["title"]}: ${it["text"]}" }
        }
        result.success(
            mapOf(
                "status" to "ok",
                "action" to "read_notifications",
                "notifications" to items,
                "tool_response" to summary,
            ),
        )
    }

    private fun handleReplyNotification(call: MethodCall, result: MethodChannel.Result) {
        val service = KrithaNotificationListenerService.instance
        if (service == null) {
            activity.startActivity(
                Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                },
            )
            result.success(
                mapOf(
                    "status" to "permission_denied",
                    "action" to "reply_notification",
                    "tool_response" to "Please allow Notification Access permission",
                ),
            )
            return
        }
        val key = call.argument<String>("notification_key")
        val replyText = (call.argument<String>("reply_text") ?: "").trim()
        val pkgFilter = call.argument<String>("app_filter")
        val sent = replyText.isNotEmpty() && service.replyToNotification(key, pkgFilter, replyText)
        result.success(
            mapOf(
                "status" to if (sent) "ok" else "error",
                "action" to "reply_notification",
                "tool_response" to if (sent) "Replied to notification" else "Could not find a replyable notification.",
            ),
        )
    }

    private fun handleScreenUiAutomation(call: MethodCall, result: MethodChannel.Result) {
        val service = KrithaAccessibilityService.instance
        if (service == null) {
            openSettings(
                Settings.ACTION_ACCESSIBILITY_SETTINGS,
                result,
                "screen_ui_automation",
                "Please allow Accessibility permission",
            )
            return
        }
        val targetPackage = (call.argument<String>("target_package") ?: "").trim()
        if (targetPackage.isNotEmpty()) {
            activity.packageManager.getLaunchIntentForPackage(targetPackage)?.let {
                activity.startActivity(it)
            }
        }
        val goal = (call.argument<String>("goal") ?: "").trim()
        val action = (call.argument<String>("action") ?: "").lowercase()
        val clickText = (call.argument<String>("text") ?: "").trim()
        when {
            action == "click" && clickText.isNotEmpty() -> {
                val ok = service.clickNodeByText(clickText)
                result.success(
                    mapOf(
                        "status" to if (ok) "ok" else "error",
                        "action" to "screen_ui_automation",
                        "tool_response" to if (ok) "Clicked \"$clickText\"" else "Could not find \"$clickText\" on screen.",
                    ),
                )
            }
            action == "back" -> {
                val ok = service.performGlobal(AccessibilityService.GLOBAL_ACTION_BACK)
                result.success(mapOf("status" to if (ok) "ok" else "error", "action" to "screen_ui_automation", "tool_response" to "Navigated back"))
            }
            action == "home" -> {
                val ok = service.performGlobal(AccessibilityService.GLOBAL_ACTION_HOME)
                result.success(mapOf("status" to if (ok) "ok" else "error", "action" to "screen_ui_automation", "tool_response" to "Went to Home screen"))
            }
            else -> {
                val lines = service.readScreenText()
                result.success(
                    mapOf(
                        "status" to "ok",
                        "action" to "screen_ui_automation",
                        "goal" to goal,
                        "screen_text" to lines,
                        "tool_response" to if (lines.isEmpty()) "Screen has no readable text nodes." else lines.take(12).joinToString(" | "),
                    ),
                )
            }
        }
    }

    private fun handleCalendarManageEvents(call: MethodCall, result: MethodChannel.Result) {
        val action = (call.argument<String>("action") ?: "list").lowercase()
        if (action == "create") {
            if (!ensureRuntimePermission(Manifest.permission.WRITE_CALENDAR, "Calendar", call, result)) {
                return
            }
            val title = (call.argument<String>("title") ?: "New Event").trim()
            val startMs = parseIsoOrNow(call.argument<String>("start_iso"))
            val endMs = call.argument<String>("end_iso")?.let { parseIsoOrNow(it) } ?: (startMs + 3600_000L)
            val calId = firstWritableCalendarId() ?: 1L
            val values = ContentValues().apply {
                put(CalendarContract.Events.DTSTART, startMs)
                put(CalendarContract.Events.DTEND, endMs)
                put(CalendarContract.Events.TITLE, title)
                put(CalendarContract.Events.CALENDAR_ID, calId)
                put(CalendarContract.Events.EVENT_TIMEZONE, java.util.TimeZone.getDefault().id)
            }
            val uri = activity.contentResolver.insert(CalendarContract.Events.CONTENT_URI, values)
            result.success(
                mapOf(
                    "status" to if (uri != null) "ok" else "error",
                    "action" to call.method,
                    "event_uri" to uri?.toString(),
                    "tool_response" to if (uri != null) "Created calendar event \"$title\"" else "Could not create calendar event.",
                ),
            )
            return
        }
        if (action == "delete") {
            if (!ensureRuntimePermission(Manifest.permission.WRITE_CALENDAR, "Calendar", call, result)) {
                return
            }
            val eventId = call.argument<String>("event_id")?.toLongOrNull()
            if (eventId == null) {
                result.success(mapOf("status" to "error", "action" to call.method, "tool_response" to "Missing event_id to delete."))
                return
            }
            val uri = ContentUris.withAppendedId(CalendarContract.Events.CONTENT_URI, eventId)
            val deleted = activity.contentResolver.delete(uri, null, null)
            result.success(
                mapOf(
                    "status" to if (deleted > 0) "ok" else "error",
                    "action" to call.method,
                    "tool_response" to if (deleted > 0) "Deleted calendar event $eventId" else "Event $eventId not found.",
                ),
            )
            return
        }
        if (!ensureRuntimePermission(Manifest.permission.READ_CALENDAR, "Calendar", call, result)) {
            return
        }
        val events = mutableListOf<Map<String, Any?>>()
        val now = System.currentTimeMillis()
        val cursor = activity.contentResolver.query(
            CalendarContract.Events.CONTENT_URI,
            arrayOf(CalendarContract.Events._ID, CalendarContract.Events.TITLE, CalendarContract.Events.DTSTART),
            "${CalendarContract.Events.DTSTART} >= ?",
            arrayOf((now - 86_400_000L).toString()),
            "${CalendarContract.Events.DTSTART} ASC",
        )
        cursor?.use {
            while (it.moveToNext() && events.size < 15) {
                events.add(
                    mapOf(
                        "id" to it.getLong(0).toString(),
                        "title" to (it.getString(1) ?: "Untitled"),
                        "start_ms" to it.getLong(2),
                    ),
                )
            }
        }
        val summary = if (events.isEmpty()) {
            "No upcoming calendar events found."
        } else {
            events.take(5).joinToString("; ") { "${it["title"]}" }
        }
        result.success(
            mapOf(
                "status" to "ok",
                "action" to call.method,
                "events" to events,
                "tool_response" to summary,
            ),
        )
    }

    private fun firstWritableCalendarId(): Long? {
        val cursor = activity.contentResolver.query(
            CalendarContract.Calendars.CONTENT_URI,
            arrayOf(CalendarContract.Calendars._ID),
            "${CalendarContract.Calendars.VISIBLE} = 1",
            null,
            null,
        )
        cursor?.use {
            if (it.moveToFirst()) return it.getLong(0)
        }
        return null
    }

    private fun parseIsoOrNow(iso: String?): Long {
        if (iso.isNullOrBlank()) return System.currentTimeMillis()
        return runCatching { java.time.Instant.parse(iso).toEpochMilli() }
            .recoverCatching {
                java.time.LocalDateTime.parse(iso)
                    .atZone(java.time.ZoneId.systemDefault())
                    .toInstant()
                    .toEpochMilli()
            }
            .getOrElse { System.currentTimeMillis() }
    }

    private fun isPackageInstalled(pkg: String): Boolean {
        return runCatching {
            activity.packageManager.getPackageInfo(pkg, 0)
            true
        }.getOrDefault(false)
    }

    private fun handleOemPackages(
        call: MethodCall,
        result: MethodChannel.Result,
        label: String,
        packages: List<String>,
    ) {
        val installedPkg = packages.firstOrNull { isPackageInstalled(it) }
        if (installedPkg == null) {
            result.success(
                mapOf(
                    "status" to "unavailable",
                    "action" to call.method,
                    "tool_response" to "$label is not installed on this device.",
                ),
            )
            return
        }
        val launch = activity.packageManager.getLaunchIntentForPackage(installedPkg)
        if (launch != null) activity.startActivity(launch)
        result.success(
            mapOf(
                "status" to "ok",
                "action" to call.method,
                "package" to installedPkg,
                "tool_response" to "Opened $label ($installedPkg)",
            ),
        )
    }

    private fun handleOemCalendar(
        call: MethodCall,
        result: MethodChannel.Result,
        label: String,
        packages: List<String>,
    ) {
        val installedPkg = packages.firstOrNull { isPackageInstalled(it) }
        if (installedPkg == null) {
            result.success(
                mapOf(
                    "status" to "unavailable",
                    "action" to call.method,
                    "tool_response" to "$label is not installed on this device.",
                ),
            )
            return
        }
        handleCalendarManageEvents(call, result)
    }

    private fun handleOemNotesOrCalendar(
        call: MethodCall,
        result: MethodChannel.Result,
        oemLabel: String,
        notesPackages: List<String>,
        calendarPackages: List<String>,
    ) {
        val app = (call.argument<String>("app") ?: "notes").lowercase()
        if (app.contains("calendar")) {
            handleOemCalendar(call, result, "$oemLabel Calendar", calendarPackages)
        } else {
            handleOemPackages(call, result, "$oemLabel Notes", notesPackages)
        }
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
