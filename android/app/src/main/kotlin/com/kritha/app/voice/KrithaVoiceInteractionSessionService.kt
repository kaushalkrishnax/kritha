package com.kritha.app.voice

import android.os.Bundle
import android.service.voice.VoiceInteractionSession
import android.service.voice.VoiceInteractionSessionService

class KrithaVoiceInteractionSessionService : VoiceInteractionSessionService() {
    override fun onNewSession(args: Bundle?): VoiceInteractionSession {
        return KrithaVoiceInteractionSession(this)
    }

    companion object {
        const val EXTRA_LAUNCH_SOURCE = "EXTRA_LAUNCH_SOURCE"
        const val LAUNCH_SOURCE_VOICE_INTERACTION = "voice_interaction"
    }
}
