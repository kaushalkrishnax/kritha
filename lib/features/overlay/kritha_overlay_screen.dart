import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:just_audio/just_audio.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../models/chat_activity.dart';
import '../../models/chat_message.dart';
import '../../services/device_tts_service.dart';
import '../../services/tts_audio_cache.dart';
import '../../services/tts_playback_pipeline.dart';
import '../../services/tts_settings.dart';
import '../../services/wake_word_bridge.dart';
import '../../services/wake_word_controller.dart';
import '../../widgets/glass_surface.dart';
import '../intelligence/models/task_registry.dart';
import '../intelligence/providers/providers.dart';
import '../models/active/active_models.dart';
import '../models/catalogue/catalogue_model.dart';
import '../chat/chat_controller.dart';
import '../chat/dictation_controller.dart';
import '../chat/live_talk_controller.dart';
import '../chat/speech_playback_controller.dart';
import '../chat/widgets/activity_card.dart';
import '../chat/widgets/composer/chat_composer.dart';
import '../chat/widgets/markdown_view.dart';
import '../chat/widgets/response_actions.dart';

/// Translucent overlay surface shown when wake word activates outside the app.
class KrithaOverlayScreen extends ConsumerStatefulWidget {
  const KrithaOverlayScreen({super.key});

  @override
  ConsumerState<KrithaOverlayScreen> createState() =>
      _KrithaOverlayScreenState();
}

class _KrithaOverlayScreenState extends ConsumerState<KrithaOverlayScreen> {
  AudioPlayer? _ttsPlayer;
  TtsPlaybackPipeline? _ttsPipeline;
  DeviceTtsSession? _deviceTts;
  ProviderSubscription<AsyncValue<ChatState>>? _ttsChatSub;
  int _ttsEpoch = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final coordinator = ref.read(wakeWordCoordinatorProvider);
      coordinator.setOverlayHandler(
        visible: true,
        onWakeWordDetected: _handleOverlayWakeWord,
      );
      unawaited(
        coordinator.activateConfiguredMode(
          fromOverlay: true,
          onDictationTranscript: _sendAndSpeakFromOverlay,
        ),
      );
    });
  }

  Future<void> _handleOverlayWakeWord() async {
    await _stopOverlayTts();
    await ref.read(speechPlaybackProvider.notifier).stop();
    if (!mounted) return;
    await ref.read(wakeWordCoordinatorProvider).activateConfiguredMode(
      fromOverlay: true,
      forceRestart: true,
      onDictationTranscript: _sendAndSpeakFromOverlay,
    );
  }

  Future<void> _sendAndSpeakFromOverlay(String transcript) async {
    await _stopOverlayTts();
    final epoch = ++_ttsEpoch;
    final active = await ref.read(activeModelsProvider.future);
    final settings = await ref.read(ttsSettingsProvider.notifier).readSettings();
    if (!mounted || epoch != _ttsEpoch) return;

    final ttsModelId =
        active.executableSelection[AiTaskId.textToSpeech] ??
        active.singleModels[ModelCapability.textToSpeech];

    TtsPlaybackPipeline? pipeline;
    DeviceTtsSession? deviceTts;
    if (ttsModelId != null) {
      final player = _ttsPlayer ??= AudioPlayer();
      pipeline = TtsPlaybackPipeline(
        engine: ref.read(intelligenceEngineProvider),
        cache: ref.read(ttsAudioCacheProvider),
        modelId: ttsModelId,
        cachingEnabled: settings.caching,
        player: player,
      );
      _ttsPipeline = pipeline;
    } else {
      deviceTts = DeviceTtsSession(driver: ref.read(deviceTtsDriverProvider));
      _deviceTts = deviceTts;
    }

    var chunkedOffset = 0;
    void addTtsText(String text) {
      pipeline?.addText(text);
      deviceTts?.addText(text);
    }

    if (settings.streaming) {
      _ttsChatSub?.close();
      _ttsChatSub = ref.listenManual(chatControllerProvider, (prev, next) {
        if (!mounted || epoch != _ttsEpoch) return;
        final streamed = next.value?.streamingText;
        if (streamed == null || streamed.length <= chunkedOffset) return;
        while (chunkedOffset < streamed.length) {
          final slice = streamed.substring(chunkedOffset);
          final boundary = RegExp(r'(?<=[.!?…])\s+|\n+').firstMatch(slice);
          if (boundary == null) break;
          final sentence = slice.substring(0, boundary.end).trim();
          chunkedOffset += boundary.end;
          if (sentence.isNotEmpty) addTtsText(sentence);
        }
      });
    }

    try {
      await ref
          .read(chatControllerProvider.notifier)
          .send(transcript, fromOverlay: true);
      _ttsChatSub?.close();
      _ttsChatSub = null;
      if (!mounted || epoch != _ttsEpoch) return;

      final messages = ref.read(chatControllerProvider).value?.messages;
      final rawReply =
          messages != null &&
              messages.isNotEmpty &&
              messages.last.role == ChatRole.assistant
          ? messages.last.text
          : '';
      final replyText = rawReply.trim();
      if (replyText.isNotEmpty) {
        if (settings.streaming) {
          if (chunkedOffset < rawReply.length) {
            addTtsText(rawReply.substring(chunkedOffset));
          }
        } else {
          addTtsText(replyText);
        }
        if (pipeline != null) {
          await pipeline.finish();
        } else if (deviceTts != null) {
          await deviceTts.finish();
        }
      }
    } finally {
      _ttsChatSub?.close();
      _ttsChatSub = null;
      if (identical(_ttsPipeline, pipeline)) _ttsPipeline = null;
      if (identical(_deviceTts, deviceTts)) _deviceTts = null;
    }
  }

  Future<void> _stopOverlayTts() async {
    _ttsEpoch++;
    _ttsChatSub?.close();
    _ttsChatSub = null;
    final pipeline = _ttsPipeline;
    _ttsPipeline = null;
    await pipeline?.cancel();
    final deviceTts = _deviceTts;
    _deviceTts = null;
    await deviceTts?.cancel();
    try {
      await _ttsPlayer?.stop();
    } on Object {
      // Best-effort stop.
    }
  }

  @override
  void dispose() {
    ref.read(wakeWordCoordinatorProvider).setOverlayHandler(visible: false);
    unawaited(_stopOverlayTts());
    unawaited(_ttsPlayer?.dispose());
    if (ref.read(liveTalkProvider).active) {
      unawaited(ref.read(liveTalkProvider.notifier).stop());
    }
    if (ref.read(dictationProvider).isActive) {
      unawaited(ref.read(dictationProvider.notifier).discard());
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chat = ref.watch(chatControllerProvider).value;
    final messages = chat?.messages ?? const <ChatMessage>[];
    final latestUser = messages.where((m) => m.role == ChatRole.user).lastOrNull;
    final latestAssistant =
        messages.where((m) => m.role == ChatRole.assistant).lastOrNull;
    final streaming = chat?.streamingText;
    final streamingSegments = chat?.streamingSegments ?? const <ChatSegment>[];
    final sending = chat?.sending ?? false;
    final failure = chat?.failure;
    final visibleSegments = streamingSegments.isNotEmpty
        ? streamingSegments
        : (!sending ? (latestAssistant?.segments ?? const <ChatSegment>[]) : const <ChatSegment>[]);

    final replyText = (streaming != null && streaming.isNotEmpty)
        ? streaming
        : (latestAssistant?.text ?? '');

    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => WakeWordBridge.dismissOverlay(),
              child: Container(color: Colors.black.withValues(alpha: 0.48)),
            ),
          ),
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.end,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (latestUser != null && latestUser.text.trim().isNotEmpty)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      KrithaSpacing.s16,
                      0,
                      KrithaSpacing.s16,
                      KrithaSpacing.s8,
                    ),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Container(
                        constraints: const BoxConstraints(maxWidth: 300),
                        padding: EdgeInsets.symmetric(
                          horizontal: KrithaSpacing.s14,
                          vertical: KrithaSpacing.s10,
                        ),
                        decoration: BoxDecoration(
                          color: KrithaColors.accentBlue,
                          borderRadius: BorderRadius.circular(KrithaRadius.xl),
                        ),
                        child: Text(
                          latestUser.text,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: KrithaColors.textOnAccent,
                            fontSize: KrithaText.sizeSm,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (replyText.isNotEmpty ||
                    visibleSegments.isNotEmpty ||
                    sending ||
                    failure != null)
                  Padding(
                    padding: EdgeInsets.fromLTRB(
                      KrithaSpacing.s16,
                      0,
                      KrithaSpacing.s16,
                      KrithaSpacing.s10,
                    ),
                    child: KrithaGlassSurface(
                      borderRadius: KrithaRadius.xl,
                      padding: EdgeInsets.all(KrithaSpacing.s14),
                      border: Border.all(color: KrithaColors.borderSubtle),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 280),
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Text(
                                    'Kritha',
                                    style: TextStyle(
                                      fontSize: KrithaText.sizeXs,
                                      fontWeight: FontWeight.w700,
                                      color: KrithaColors.accentLightBlue,
                                    ),
                                  ),
                                  const Spacer(),
                                  IconButton(
                                    tooltip: 'Open in app',
                                    visualDensity: VisualDensity.compact,
                                    onPressed: () => WakeWordBridge.openMainApp(
                                      sessionId: chat?.currentSessionId,
                                    ),
                                    icon: KrithaIcon(
                                      icon: HugeIcons.strokeRoundedArrowExpand,
                                      size: KrithaIcons.sm,
                                      color: KrithaColors.textMuted,
                                    ),
                                  ),
                                ],
                              ),
                              if (visibleSegments.isNotEmpty)
                                for (final seg in visibleSegments)
                                  if (seg.kind == ChatSegmentKind.activity &&
                                      seg.activity != null)
                                    ActivityCard(
                                      activity: seg.activity!,
                                      isExpanded: seg.activity!.isExpanded,
                                      onToggle: () => ref
                                          .read(chatControllerProvider.notifier)
                                          .toggleStreamingActivityExpanded(
                                            seg.activity!.id,
                                          ),
                                    )
                                  else if (seg.text.isNotEmpty)
                                    MarkdownView(data: seg.text),
                              if (failure != null && !sending)
                                Text(
                                  failure.message,
                                  style: TextStyle(
                                    color: KrithaColors.error,
                                    fontSize: KrithaText.sizeSm,
                                  ),
                                )
                              else if (visibleSegments.isEmpty &&
                                  replyText.isEmpty &&
                                  sending)
                                const WorkingIndicatorRow()
                              else if (visibleSegments.isEmpty)
                                MarkdownView(data: replyText),
                              if (replyText.isNotEmpty &&
                                  !sending &&
                                  latestAssistant != null)
                                ResponseActions(
                                  text: replyText,
                                  usage: chat?.usageByMessageId[latestAssistant.id],
                                  isSpeaking: ref.watch(
                                    speechPlaybackProvider.select(
                                      (s) => s.isPlaying(latestAssistant.id),
                                    ),
                                  ),
                                  onSpeak: () => ref
                                      .read(speechPlaybackProvider.notifier)
                                      .toggleSpeak(
                                        messageId: latestAssistant.id,
                                        text: replyText,
                                      ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                const ChatComposer(fromOverlay: true),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
