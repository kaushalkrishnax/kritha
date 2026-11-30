package com.kritha.app.wakeword

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.AudioRecordingConfiguration
import android.media.MediaRecorder
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.os.SystemClock
import android.provider.Settings
import android.util.Log
import androidx.core.content.ContextCompat
import com.kritha.app.MainActivity
import com.kritha.app.R
import java.util.concurrent.atomic.AtomicBoolean
import java.util.concurrent.atomic.AtomicReference
import kotlin.concurrent.thread

class WakeWordForegroundService : Service() {
    companion object {
        private const val TAG = "KrithaWakeWord"
        private const val CHANNEL_ID = "kritha_wake_word"
        private const val NOTIFICATION_ID = 4210
        private const val ACTION_STOP = "com.kritha.app.wakeword.STOP"
        private const val ACTION_TOGGLE = "com.kritha.app.wakeword.TOGGLE"
        private const val ACTION_LIVE_START = "com.kritha.app.wakeword.LIVE_START"
        private const val ACTION_LIVE_UPDATE = "com.kritha.app.wakeword.LIVE_UPDATE"
        private const val ACTION_LIVE_STOP = "com.kritha.app.wakeword.LIVE_STOP"
        private const val ACTION_LIVE_END = "com.kritha.app.wakeword.LIVE_END"
        private const val ACTION_LIVE_MUTE = "com.kritha.app.wakeword.LIVE_MUTE"
        private const val EXTRA_LIVE_MUTED = "live.muted"
        private const val EXTRA_LIVE_SESSION_ID = "live.sessionId"
        private const val SAMPLE_RATE = 16_000
        private const val WINDOW_SAMPLES = 16_000
        private const val SLICE_SAMPLES = 4_000
        private const val DETECTION_THRESHOLD = 0.65f
        private const val DETECTION_COOLDOWN_MS = 4_000L

        @Volatile
        var isRunning: Boolean = false
            private set

        @Volatile
        private var instance: WakeWordForegroundService? = null

        fun start(context: Context) {
            val intent = Intent(context, WakeWordForegroundService::class.java)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun startLiveTalk(context: Context, sessionId: String?) {
            val intent = Intent(context, WakeWordForegroundService::class.java).apply {
                action = ACTION_LIVE_START
                if (!sessionId.isNullOrBlank()) putExtra(EXTRA_LIVE_SESSION_ID, sessionId)
            }
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                context.startForegroundService(intent)
            } else {
                context.startService(intent)
            }
        }

        fun updateLiveTalk(context: Context, muted: Boolean, sessionId: String?) {
            val service = instance ?: return
            service.liveTalkMuted.set(muted)
            if (!sessionId.isNullOrBlank()) {
                service.liveTalkSessionId = sessionId
            }
            if (service.liveTalkActive.get()) {
                service.refreshNotification()
            }
        }

        fun stopLiveTalk(context: Context) {
            val service = instance
            if (service != null) {
                service.finishLiveTalkMode()
            } else {
                context.getSystemService(NotificationManager::class.java)?.cancel(NOTIFICATION_ID)
            }
        }

        fun stop(context: Context) {
            context.stopService(Intent(context, WakeWordForegroundService::class.java))
        }

        fun pauseForMic() {
            instance?.let { service ->
                service.pausedForMic.set(true)
                service.stopListening()
            }
        }

        fun resumeAfterMic() {
            instance?.let { service ->
                if (service.pausedForMic.compareAndSet(true, false) && !service.paused.get()) {
                    service.startListening()
                }
            }
        }

        fun onOverlayFinished() {
            instance?.let { service ->
                service.overlayActive.set(false)
                service.pausedForMic.set(false)
                if (!service.paused.get()) {
                    service.startListening()
                }
            }
        }
    }

    private val listening = AtomicBoolean(false)
    private val paused = AtomicBoolean(false)
    private val pausedForMic = AtomicBoolean(false)
    private val pausedForExternalMic = AtomicBoolean(false)
    private val overlayActive = AtomicBoolean(false)
    private val liveTalkActive = AtomicBoolean(false)
    private val liveTalkMuted = AtomicBoolean(false)
    private val wakeWordWasRunningBeforeLive = AtomicBoolean(false)
    @Volatile private var liveTalkSessionId: String? = null
    @Volatile private var liveTalkStartedAtMs: Long = 0L
    @Volatile private var wakeWordAudioSessionId: Int = AudioManager.AUDIO_SESSION_ID_GENERATE
    private val recorder = AtomicReference<AudioRecord?>(null)
    private val mainHandler = Handler(Looper.getMainLooper())
    private var recordingCallback: AudioManager.AudioRecordingCallback? = null
    private var liveTalkFocusRequest: AudioFocusRequest? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var lastDetectionAt = 0L

    override fun onCreate() {
        super.onCreate()
        instance = this
        isRunning = true
        createNotificationChannel()
        startForegroundCompat(buildNotification())
        acquireWakeLock()
        registerRecordingCallback()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                stopSelf()
                return START_NOT_STICKY
            }
            ACTION_TOGGLE -> {
                if (paused.get()) {
                    paused.set(false)
                    startListening()
                } else {
                    paused.set(true)
                    stopListening()
                }
                refreshNotification()
            }
            ACTION_LIVE_START -> {
                val sid = intent.getStringExtra(EXTRA_LIVE_SESSION_ID)
                beginLiveTalkMode(sid)
            }
            ACTION_LIVE_UPDATE -> {
                liveTalkMuted.set(intent.getBooleanExtra(EXTRA_LIVE_MUTED, false))
                intent.getStringExtra(EXTRA_LIVE_SESSION_ID)?.let { liveTalkSessionId = it }
                if (liveTalkActive.get()) refreshNotification()
            }
            ACTION_LIVE_STOP -> finishLiveTalkMode()
            ACTION_LIVE_END -> {
                WakeWordEvents.emitLiveTalkAction("end")
                finishLiveTalkMode()
            }
            ACTION_LIVE_MUTE -> {
                val nextMuted = !liveTalkMuted.get()
                liveTalkMuted.set(nextMuted)
                refreshNotification()
                WakeWordEvents.emitLiveTalkAction("mute_toggle")
            }
            else -> {
                wakeWordWasRunningBeforeLive.set(true)
                if (!paused.get() && !liveTalkActive.get()) startListening()
                refreshNotification()
            }
        }
        return START_STICKY
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        isRunning = false
        paused.set(true)
        unregisterRecordingCallback()
        abandonLiveTalkAudioFocus()
        stopListening()
        KrithaOverlayActivity.stopIfActive()
        wakeLock?.let { if (it.isHeld) it.release() }
        wakeLock = null
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun beginLiveTalkMode(sessionId: String?) {
        if (!liveTalkActive.get()) {
            wakeWordWasRunningBeforeLive.set(
                listening.get() ||
                    pausedForMic.get() ||
                    (!paused.get() && wakeWordWasRunningBeforeLive.get()),
            )
            liveTalkStartedAtMs = System.currentTimeMillis()
            requestLiveTalkAudioFocus()
        }
        pausedForMic.set(false)
        pausedForExternalMic.set(false)
        liveTalkActive.set(true)
        liveTalkMuted.set(false)
        if (!sessionId.isNullOrBlank()) liveTalkSessionId = sessionId
        stopListening()
        refreshNotification()
    }

    private fun finishLiveTalkMode() {
        if (!liveTalkActive.compareAndSet(true, false)) return
        liveTalkMuted.set(false)
        liveTalkSessionId = null
        pausedForMic.set(false)
        pausedForExternalMic.set(false)
        abandonLiveTalkAudioFocus()
        if (wakeWordWasRunningBeforeLive.get() && !paused.get()) {
            refreshNotification()
            startListening()
            mainHandler.postDelayed({
                if (isRunning && !liveTalkActive.get() && !paused.get() && !listening.get()) {
                    startListening()
                }
            }, 350L)
        } else {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.N) {
                stopForeground(STOP_FOREGROUND_REMOVE)
            } else {
                @Suppress("DEPRECATION")
                stopForeground(true)
            }
            getSystemService(NotificationManager::class.java)?.cancel(NOTIFICATION_ID)
            stopSelf()
        }
    }

    private fun startListening() {
        if (paused.get() ||
            pausedForMic.get() ||
            pausedForExternalMic.get() ||
            overlayActive.get() ||
            liveTalkActive.get() ||
            !WakeWordNative.available
        ) {
            return
        }
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) !=
            PackageManager.PERMISSION_GRANTED
        ) {
            Log.w(TAG, "Microphone permission is not granted; stopping wake-word service")
            stopSelf()
            return
        }
        if (!listening.compareAndSet(false, true)) return

        thread(name = "KrithaWakeWord", isDaemon = true) {
            val audioRecord = createAudioRecord()
            if (audioRecord == null) {
                listening.set(false)
                return@thread
            }
            recorder.set(audioRecord)
            wakeWordAudioSessionId = audioRecord.audioSessionId
            try {
                audioRecord.startRecording()
                runDetectionLoop(audioRecord)
            } catch (error: Throwable) {
                Log.e(TAG, "Wake-word recording loop failed", error)
            } finally {
                wakeWordAudioSessionId = AudioManager.AUDIO_SESSION_ID_GENERATE
                recorder.compareAndSet(audioRecord, null)
                runCatching { audioRecord.stop() }
                audioRecord.release()
                listening.set(false)
            }
        }
    }

    private fun runDetectionLoop(audioRecord: AudioRecord) {
        val window = ShortArray(WINDOW_SAMPLES)
        val slice = ShortArray(SLICE_SAMPLES)
        while (listening.get()) {
            var offset = 0
            while (offset < SLICE_SAMPLES && listening.get()) {
                val read = audioRecord.read(slice, offset, SLICE_SAMPLES - offset)
                if (read <= 0) return
                offset += read
            }
            if (offset < SLICE_SAMPLES) return

            System.arraycopy(window, SLICE_SAMPLES, window, 0, WINDOW_SAMPLES - SLICE_SAMPLES)
            System.arraycopy(slice, 0, window, WINDOW_SAMPLES - SLICE_SAMPLES, SLICE_SAMPLES)

            val confidence = runCatching { WakeWordNative.runInference(window)?.firstOrNull() }
                .onFailure { Log.e(TAG, "Wake-word inference failed", it) }
                .getOrNull() ?: continue

            val now = SystemClock.elapsedRealtime()
            if (confidence >= DETECTION_THRESHOLD && now - lastDetectionAt >= DETECTION_COOLDOWN_MS) {
                lastDetectionAt = now
                onWakeWordDetected(confidence)
            }
        }
    }

    private fun onWakeWordDetected(confidence: Float) {
        Log.i(TAG, "Wake word detected with confidence=$confidence")
        if (KrithaOverlayActivity.isInstanceActive) {
            WakeWordEvents.emitToOverlay(confidence)
            return
        }
        if (MainActivity.isResumed && WakeWordBridge.isMainChatActive) {
            WakeWordEvents.emitToMain(confidence)
            return
        }

        val canOverlay = Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
            Settings.canDrawOverlays(this)
        val targetClass = if (canOverlay) {
            KrithaOverlayActivity::class.java
        } else {
            MainActivity::class.java
        }
        runCatching {
            startActivity(
                Intent(this, targetClass).apply {
                    addFlags(
                        Intent.FLAG_ACTIVITY_NEW_TASK or
                            Intent.FLAG_ACTIVITY_CLEAR_TOP or
                            Intent.FLAG_ACTIVITY_SINGLE_TOP or
                            Intent.FLAG_ACTIVITY_NO_ANIMATION,
                    )
                    putExtra(MainActivity.EXTRA_WAKE_WORD_CONFIDENCE, confidence)
                },
            )
        }.onFailure {
            Log.e(TAG, "Could not open Kritha after wake-word detection", it)
        }
    }

    private fun createAudioRecord(): AudioRecord? {
        val minimum = AudioRecord.getMinBufferSize(
            SAMPLE_RATE,
            AudioFormat.CHANNEL_IN_MONO,
            AudioFormat.ENCODING_PCM_16BIT,
        )
        if (minimum <= 0) {
            Log.e(TAG, "Unsupported microphone sample format: $minimum")
            return null
        }
        return runCatching {
            AudioRecord(
                MediaRecorder.AudioSource.VOICE_RECOGNITION,
                SAMPLE_RATE,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                maxOf(minimum, WINDOW_SAMPLES * 2),
            ).takeIf { it.state == AudioRecord.STATE_INITIALIZED }
        }.onFailure { Log.e(TAG, "Could not initialize AudioRecord", it) }.getOrNull()
    }

    private fun registerRecordingCallback() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
        val audioManager = getSystemService(AudioManager::class.java) ?: return
        val callback = object : AudioManager.AudioRecordingCallback() {
            override fun onRecordingConfigChanged(configs: MutableList<AudioRecordingConfiguration>) {
                if (liveTalkActive.get()) return
                val ownSession = wakeWordAudioSessionId
                val externalActive = configs.any {
                    it.clientAudioSessionId != ownSession
                }
                if (externalActive) {
                    if (pausedForExternalMic.compareAndSet(false, true)) {
                        stopListening()
                    }
                } else {
                    if (pausedForExternalMic.compareAndSet(true, false)) {
                        startListening()
                    }
                }
            }
        }
        recordingCallback = callback
        audioManager.registerAudioRecordingCallback(callback, mainHandler)
    }

    private fun unregisterRecordingCallback() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.N) return
        val callback = recordingCallback ?: return
        recordingCallback = null
        getSystemService(AudioManager::class.java)?.unregisterAudioRecordingCallback(callback)
    }

    private fun requestLiveTalkAudioFocus() {
        val audioManager = getSystemService(AudioManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val attrs = AudioAttributes.Builder()
                .setUsage(AudioAttributes.USAGE_ASSISTANT)
                .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                .build()
            val req = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT)
                .setAudioAttributes(attrs)
                .setAcceptsDelayedFocusGain(false)
                .build()
            liveTalkFocusRequest = req
            audioManager.requestAudioFocus(req)
        } else {
            @Suppress("DEPRECATION")
            audioManager.requestAudioFocus(
                null,
                AudioManager.STREAM_VOICE_CALL,
                AudioManager.AUDIOFOCUS_GAIN_TRANSIENT,
            )
        }
    }

    private fun abandonLiveTalkAudioFocus() {
        val audioManager = getSystemService(AudioManager::class.java) ?: return
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            liveTalkFocusRequest?.let { audioManager.abandonAudioFocusRequest(it) }
            liveTalkFocusRequest = null
        } else {
            @Suppress("DEPRECATION")
            audioManager.abandonAudioFocus(null)
        }
    }

    private fun stopListening() {
        listening.set(false)
        recorder.get()?.let { runCatching { it.stop() } }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val manager = getSystemService(NotificationManager::class.java)
        manager.createNotificationChannel(
            NotificationChannel(CHANNEL_ID, "Wake-word listening", NotificationManager.IMPORTANCE_LOW).apply {
                description = "Shown while Hey Kritha wake-word listening is enabled"
                setShowBadge(false)
            },
        )
    }

    private fun buildNotification(): Notification {
        if (liveTalkActive.get()) {
            return buildLiveTalkNotification()
        }
        val openApp = packageManager.getLaunchIntentForPackage(packageName)?.let { intent ->
            PendingIntent.getActivity(
                this,
                0,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        val toggle = PendingIntent.getService(
            this,
            1,
            Intent(this, WakeWordForegroundService::class.java).setAction(ACTION_TOGGLE),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val stop = PendingIntent.getService(
            this,
            2,
            Intent(this, WakeWordForegroundService::class.java).setAction(ACTION_STOP),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this).setPriority(Notification.PRIORITY_LOW)
        }
        return builder
            .setSmallIcon(R.drawable.ic_stat_kritha)
            .setContentTitle(if (paused.get()) "Kritha wake word paused" else "Kritha is listening")
            .setContentText(if (paused.get()) "Tap Resume to continue" else "Listening for Hey Kritha")
            .setContentIntent(openApp)
            .setOngoing(true)
            .addAction(0, if (paused.get()) "Resume" else "Pause", toggle)
            .addAction(0, "Stop", stop)
            .build()
    }

    private fun buildLiveTalkNotification(): Notification {
        val openChatIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP,
            )
            putExtra(MainActivity.EXTRA_NAVIGATE_ROUTE, "/chat")
            liveTalkSessionId?.let { putExtra(MainActivity.EXTRA_NAVIGATE_SESSION_ID, it) }
        }
        val openChat = PendingIntent.getActivity(
            this,
            10,
            openChatIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val endPending = PendingIntent.getService(
            this,
            11,
            Intent(this, WakeWordForegroundService::class.java).setAction(ACTION_LIVE_END),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val mutePending = PendingIntent.getService(
            this,
            12,
            Intent(this, WakeWordForegroundService::class.java).setAction(ACTION_LIVE_MUTE),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
        val isMuted = liveTalkMuted.get()
        val bodyText = if (isMuted) {
            "Your mic is muted. Tap Unmute to continue talking.\n\nSay 'Stop' to end Live, or swipe down from the top of your screen to find this notification."
        } else {
            "The mic is on, so Kritha can hear and respond.\n\nSay 'Stop' to end Live, or swipe down from the top of your screen to find this notification."
        }
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this).setPriority(Notification.PRIORITY_LOW)
        }
        return builder
            .setSmallIcon(R.drawable.ic_stat_kritha)
            .setContentTitle("Live with Kritha")
            .setContentText(if (isMuted) "Your mic is muted." else "The mic is on, so Kritha can hear and respond.")
            .setStyle(Notification.BigTextStyle().bigText(bodyText))
            .setWhen(liveTalkStartedAtMs)
            .setUsesChronometer(true)
            .setContentIntent(openChat)
            .setOngoing(true)
            .addAction(0, "End", endPending)
            .addAction(0, if (isMuted) "Unmute" else "Mute", mutePending)
            .build()
    }

    private fun startForegroundCompat(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, notification, ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE)
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun refreshNotification() {
        getSystemService(NotificationManager::class.java).notify(NOTIFICATION_ID, buildNotification())
    }

    private fun acquireWakeLock() {
        wakeLock = getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "$packageName:wakeword")
            .apply { setReferenceCounted(false); acquire(8 * 60 * 60 * 1000L) }
    }
}
