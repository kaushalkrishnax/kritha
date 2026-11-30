package com.kritha.app.voice

import android.content.Context
import android.content.Intent
import android.os.Bundle
import android.service.voice.VoiceInteractionSession
import com.kritha.app.wakeword.KrithaOverlayActivity

class KrithaVoiceInteractionSession(context: Context) : VoiceInteractionSession(context) {
    override fun onShow(args: Bundle?, showFlags: Int) {
        super.onShow(args, showFlags)
        setUiEnabled(false)

        val intent = Intent(context, KrithaOverlayActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP or
                    Intent.FLAG_ACTIVITY_NO_ANIMATION,
            )
            putExtra(
                KrithaVoiceInteractionSessionService.EXTRA_LAUNCH_SOURCE,
                KrithaVoiceInteractionSessionService.LAUNCH_SOURCE_VOICE_INTERACTION,
            )
        }
        runCatching { startAssistantActivity(intent) }
            .onFailure { context.startActivity(intent) }
        hide()
    }
}
