import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/mime_types.dart';
import '../../core/providers.dart';
import '../../data/app_database.dart';
import '../../models/chat_activity.dart';
import '../../models/chat_attachment.dart';
import '../../models/chat_message.dart';
import '../../models/chat_session.dart';
import '../../services/personalization_settings.dart';
import '../intelligence/intelligence_exception.dart';
import '../intelligence/models/ai_input.dart';
import '../intelligence/models/ai_response.dart';
import '../intelligence/models/task_registry.dart';
import '../intelligence/models/tool_models.dart';
import '../intelligence/providers/providers.dart';
import '../models/active/active_models.dart';
import '../models/catalogue/catalogue_model.dart';
import '../providers/provider_stores.dart';
import 'conversation_context.dart';
import 'widgets/activity_card.dart';

/// A reply that could not be produced, scoped to the chat that asked for it.
class ChatFailure {
  const ChatFailure({
    required this.sessionId,
    required this.message,
    required this.retryable,
  });

  final String sessionId;
  final String message;
  final bool retryable;
}

class ChatState {
  const ChatState({
    required this.sessions,
    required this.archivedSessions,
    required this.messages,
    this.currentSessionId,
    this.sending = false,
    this.generatingImage = false,
    this.streamingText,
    this.streamingSegments = const <ChatSegment>[],
    this.autoExpandUpcomingActivities = false,
    this.failure,
    this.usageByMessageId = const <String, Map<String, String>>{},
  });

  /// Active (non-archived) sessions, pinned first and then newest first.
  final List<ChatSession> sessions;
  final List<ChatSession> archivedSessions;
  final String? currentSessionId;
  final List<ChatMessage> messages;
  final bool sending;
  final bool generatingImage;

  /// Assistant text produced so far for the in-flight reply.
  final String? streamingText;

  /// Ordered multi-turn activities and response text blocks for the in-flight reply.
  final List<ChatSegment> streamingSegments;

  /// Once the user opens an activity during streaming, upcoming ones open by default.
  final bool autoExpandUpcomingActivities;

  /// The last reply failure for this chat, cleared on the next attempt.
  final ChatFailure? failure;

  /// Per-message usage diagnostics keyed by assistant message ID.
  final Map<String, Map<String, String>> usageByMessageId;

  /// A fresh chat that has not been written to SQLite yet.
  bool get isDraft => currentSessionId == null;

  ChatSession? get currentSession {
    for (final session in sessions) {
      if (session.id == currentSessionId) return session;
    }
    for (final session in archivedSessions) {
      if (session.id == currentSessionId) return session;
    }
    return null;
  }

  ChatState copyWith({
    List<ChatSession>? sessions,
    List<ChatSession>? archivedSessions,
    String? currentSessionId,
    List<ChatMessage>? messages,
    bool? sending,
    bool? generatingImage,
    String? streamingText,
    List<ChatSegment>? streamingSegments,
    bool? autoExpandUpcomingActivities,
    ChatFailure? failure,
    Map<String, Map<String, String>>? usageByMessageId,
    bool clearCurrentSession = false,
    bool clearStreaming = false,
    bool clearStreamingText = false,
    bool clearFailure = false,
  }) {
    return ChatState(
      sessions: sessions ?? this.sessions,
      archivedSessions: archivedSessions ?? this.archivedSessions,
      currentSessionId: clearCurrentSession
          ? null
          : (currentSessionId ?? this.currentSessionId),
      messages: messages ?? this.messages,
      sending: sending ?? this.sending,
      generatingImage: generatingImage ?? this.generatingImage,
      streamingText: (clearStreaming || clearStreamingText)
          ? null
          : (streamingText ?? this.streamingText),
      streamingSegments: clearStreaming
          ? const <ChatSegment>[]
          : (streamingSegments ?? this.streamingSegments),
      autoExpandUpcomingActivities: clearStreaming
          ? false
          : (autoExpandUpcomingActivities ?? this.autoExpandUpcomingActivities),
      failure: clearFailure ? null : (failure ?? this.failure),
      usageByMessageId: usageByMessageId ?? this.usageByMessageId,
    );
  }
}

final chatControllerProvider = AsyncNotifierProvider<ChatController, ChatState>(
  ChatController.new,
);

class ChatController extends AsyncNotifier<ChatState> {
  static final RegExp _messageSequence = RegExp(r'-(\d{6})-[ua]$');
  static const _contextBuilder = ConversationContextBuilder();

  StreamIterator<AiResponse>? _activeIterator;
  Future<void>? _activeRequest;
  Future<void>? _selection;
  int _generation = 0;
  int _sessionEpoch = 0;
  int _refreshEpoch = 0;
  int _activityCounter = 0;
  final Map<String, bool> _streamingExpandOverrides = <String, bool>{};
  bool _requestActive = false;
  bool _requestCanceled = false;
  final math.Random _random = math.Random();

  @override
  Future<ChatState> build() async {
    ref.onDispose(_cancelActiveGeneration);
    final database = ref.watch(databaseProvider);
    await database.adoptOrphanMessages();
    return _load(selectMostRecent: false);
  }

  Future<ChatState> _load({bool selectMostRecent = false}) async {
    final database = ref.read(databaseProvider);
    final sessions = await database.allSessions();
    final archived = await database.allSessions(archived: true);
    final currentId = selectMostRecent ? _mostRecentId(sessions) : null;

    final messages = currentId == null
        ? const <ChatMessage>[]
        : await database.messagesForSession(currentId);
    final usage = await _loadUsageMap();
    return ChatState(
      sessions: sessions,
      archivedSessions: archived,
      currentSessionId: currentId,
      messages: messages,
      usageByMessageId: usage,
    );
  }

  static const _usagePrefsKey = 'kritha.usage.v1';

  static Future<Map<String, Map<String, String>>> _loadUsageMap() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_usagePrefsKey);
      if (raw == null || raw.isEmpty) return const {};
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return const {};
      return {
        for (final entry in decoded.entries)
          if (entry.value is Map)
            '${entry.key}': {
              for (final kv in (entry.value as Map).entries)
                '${kv.key}': '${kv.value}',
            },
      };
    } on Object {
      return const {};
    }
  }

  Future<void> _recordProviderUsage(String providerId, {required bool ok}) async {
    try {
      final store = ref.read(providerUsageStoreProvider);
      final map = await store.read();
      final current = map[providerId] ?? const ProviderUsage();
      await store.write({...map, providerId: current.record(ok: ok)});
    } on Object {
      // Provider usage recording is best-effort.
    }
  }

  static Future<void> _saveUsageMap(Map<String, Map<String, String>> map) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final keys = map.keys.toList();
      final trimmed = keys.length > 200
          ? {for (final k in keys.sublist(keys.length - 200)) k: map[k]!}
          : map;
      await prefs.setString(_usagePrefsKey, jsonEncode(trimmed));
    } on Object {
      // Usage diagnostics persistence is best-effort.
    }
  }

  static String? _mostRecentId(List<ChatSession> sessions) {
    if (sessions.isEmpty) return null;
    var latest = sessions.first;
    for (final session in sessions) {
      if (session.updatedAt.isAfter(latest.updatedAt)) latest = session;
    }
    return latest.id;
  }

  /// Starts an unsaved chat; row is persisted on first prompt to avoid empty entries.
  void newChat() {
    final current = state.value;
    if (current == null) return;
    _sessionEpoch++;
    _selection = null;
    _abortGeneration();
    state = AsyncData(
      current.copyWith(
        clearCurrentSession: true,
        messages: const [],
        sending: false,
        clearStreaming: true,
        clearFailure: true,
      ),
    );
  }

  Future<void> selectSession(String id) {
    final future = _selectSession(id);
    _selection = future;
    return future.whenComplete(() {
      if (identical(_selection, future)) _selection = null;
    });
  }

  Future<void> _selectSession(String id) async {
    final current = state.value;
    if (current == null || current.currentSessionId == id) return;
    final epoch = ++_sessionEpoch;
    _abortGeneration();
    try {
      final messages = await ref.read(databaseProvider).messagesForSession(id);
      if (!ref.mounted || epoch != _sessionEpoch) return;
      final latest = state.value ?? current;
      state = AsyncData(
        latest.copyWith(
          currentSessionId: id,
          messages: messages,
          sending: false,
          clearStreaming: true,
          clearFailure: true,
        ),
      );
    } on Object {
      if (!ref.mounted || epoch != _sessionEpoch) return;
      final latest = state.value ?? current;
      state = AsyncData(latest.copyWith(sending: false, clearStreaming: true));
    }
  }

  static String dailyDeterministicSessionId(DateTime date) {
    final y = date.year;
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return 'overlay_deterministic_$y-$m-$d';
  }

  Future<void> send(
    String rawText, {
    List<ChatAttachment> attachments = const [],
    String? editingMessageId,
    bool generateImage = false,
    bool fromOverlay = false,
  }) async {
    final text = rawText.trim();
    if (text.isEmpty && attachments.isEmpty) return;
    if (!await _selectionSettled()) return;

    final current = state.value;
    if (current == null || current.sending) return;

    if (_requestActive) {
      // Let canceled requests unwind before new prompt; duplicate sends are ignored.
      if (!_requestCanceled) return;
      final active = _activeRequest;
      if (active != null) {
        try {
          await active;
        } on Object {
          // Failures are reported via chat state.
        }
      }
      if (_requestActive) return;
    }

    final latest = state.value;
    if (latest == null || latest.sending) return;
    _requestCanceled = false;
    await _runRequest(
      () => _send(
        text,
        attachments: attachments,
        editingMessageId: editingMessageId,
        generateImage: generateImage,
        fromOverlay: fromOverlay,
      ),
    );
  }

  Future<bool> _selectionSettled() async {
    while (true) {
      final selection = _selection;
      if (selection == null) return ref.mounted;
      try {
        await selection;
      } on Object {
        return false;
      }
      if (identical(_selection, selection)) return ref.mounted;
    }
  }

  Future<void> _runRequest(Future<void> Function() body) async {
    _requestActive = true;
    final done = Completer<void>();
    _activeRequest = done.future;
    try {
      await body();
    } finally {
      _requestActive = false;
      if (identical(_activeRequest, done.future)) _activeRequest = null;
      done.complete();
    }
  }

  Future<void> _send(
    String text, {
    required List<ChatAttachment> attachments,
    String? editingMessageId,
    bool generateImage = false,
    bool fromOverlay = false,
  }) async {
    final current = state.value;
    if (current == null) return;

    final generation = ++_generation;
    // Ignore in-flight navigation loading to avoid replacing active transcript.
    _sessionEpoch++;
    final database = ref.read(databaseProvider);
    final now = _nextTimestamp(
      current.messages.isEmpty ? null : current.messages.last.createdAt,
    );

    final isOverlayDeterministic =
        fromOverlay &&
        attachments.isEmpty &&
        editingMessageId == null &&
        ref.read(toolRegistryProvider).matchDeterministic(text) != null;

    var existingSessionId = current.currentSessionId;
    if (fromOverlay &&
        !isOverlayDeterministic &&
        existingSessionId != null &&
        existingSessionId.startsWith('overlay_deterministic_')) {
      existingSessionId = null;
    }

    late String sessionId;
    var sessions = current.sessions;
    var messages = current.messages;
    var createdNewSession = false;

    if (isOverlayDeterministic) {
      final dailyId = dailyDeterministicSessionId(now);
      final existingDaily = sessions.where((s) => s.id == dailyId).firstOrNull;
      if (existingDaily != null) {
        sessionId = dailyId;
        messages = await database.messagesForSession(dailyId);
        if (generation != _generation || !ref.mounted) return;
      } else {
        final session = ChatSession(
          id: dailyId,
          title: _titleFor(text, attachments),
          createdAt: now,
          updatedAt: now,
        );
        try {
          await database.saveSession(session);
        } on Object {
          _publishCurrentFailure('The chat could not be created.', generation);
          return;
        }
        if (generation != _generation || !ref.mounted) {
          await _deleteSessionQuietly(database, session.id);
          return;
        }
        sessionId = session.id;
        createdNewSession = true;
        messages = const [];
        try {
          sessions = await database.allSessions();
        } on Object {
          sessions = [...current.sessions, session];
        }
      }
    } else if (existingSessionId == null) {
      final session = ChatSession(
        id: 'session-${now.microsecondsSinceEpoch}-$_sessionEpoch',
        title: _titleFor(text, attachments),
        createdAt: now,
        updatedAt: now,
      );
      try {
        await database.saveSession(session);
      } on Object {
        _publishCurrentFailure('The chat could not be created.', generation);
        return;
      }
      if (generation != _generation || !ref.mounted) {
        await _deleteSessionQuietly(database, session.id);
        return;
      }
      sessionId = session.id;
      createdNewSession = true;
      messages = const [];
      try {
        sessions = await database.allSessions();
      } on Object {
        sessions = [...current.sessions, session];
      }
    } else {
      sessionId = existingSessionId;
    }

    // Editing a prompt restarts conversation: target and later turns are deleted.
    if (editingMessageId != null) {
      ChatMessage? target;
      for (final message in messages) {
        if (message.id == editingMessageId) {
          target = message;
          break;
        }
      }
      if (target != null) {
        messages = messages
            .takeWhile((message) => message.id != editingMessageId)
            .toList();
        try {
          await database.deleteMessagesFromId(sessionId, target.id);
        } on Object {
          _publishCurrentFailure(
            'The prompt could not be updated.',
            generation,
          );
          return;
        }
      }
    }
    if (generation != _generation || !ref.mounted) return;

    final userMessage = ChatMessage(
      id: _messageId(sessionId, _nextSequence(messages), ChatRole.user),
      role: ChatRole.user,
      text: text,
      createdAt: now,
      attachments: attachments,
    );
    final history = [...messages, userMessage];
    final latest = state.value;
    if (latest == null) {
      if (createdNewSession) {
        await _deleteSessionQuietly(database, sessionId);
      }
      return;
    }

    state = AsyncData(
      latest.copyWith(
        sessions: createdNewSession ? sessions : latest.sessions,
        currentSessionId: sessionId,
        messages: history,
        sending: true,
        streamingText: '',
        clearFailure: true,
      ),
    );

    try {
      await database.saveMessage(userMessage, sessionId: sessionId);
    } on Object {
      _removeUnsavedUserMessage(sessionId, userMessage, generation);
      return;
    }
    try {
      await database.touchSession(sessionId, now);
    } on Object {
      // The turn is persisted; a stale session timestamp is recoverable.
    }
    if (generation != _generation) {
      await _discardMessageIfSessionMissing(database, sessionId, userMessage);
      return;
    }

    await _generateReply(
      sessionId: sessionId,
      messages: history,
      generation: generation,
      generateImage: generateImage,
    );
  }

  /// Regenerates the reply for the last user turn without saving it again.
  Future<void> retryReply() async {
    if (!await _selectionSettled()) return;
    final current = state.value;
    final failure = current?.failure;
    if (current == null ||
        failure == null ||
        current.sending ||
        current.currentSessionId != failure.sessionId ||
        !failure.retryable) {
      return;
    }
    final messages = current.messages;
    if (messages.isEmpty || messages.last.role != ChatRole.user) return;

    if (_requestActive) {
      if (!_requestCanceled) return;
      final active = _activeRequest;
      if (active != null) {
        try {
          await active;
        } on Object {
          // Failures are reported via chat state.
        }
      }
      if (_requestActive) return;
    }

    final latest = state.value;
    final latestFailure = latest?.failure;
    if (latest == null ||
        latest.sending ||
        !identical(latestFailure, failure) ||
        latest.currentSessionId != failure.sessionId) {
      return;
    }

    _requestCanceled = false;
    await _runRequest(() => _retryReplyBody(failure));
  }

  Future<void> _retryReplyBody(ChatFailure failure) async {
    final current = state.value;
    if (current == null || !identical(current.failure, failure)) return;
    final messages = current.messages;
    if (messages.isEmpty || messages.last.role != ChatRole.user) return;

    final generation = ++_generation;
    _sessionEpoch++;
    state = AsyncData(
      current.copyWith(sending: true, streamingText: '', clearFailure: true),
    );

    final database = ref.read(databaseProvider);
    late final List<ChatMessage> persisted;
    try {
      persisted = await database.messagesForSession(failure.sessionId);
    } on Object {
      _publishFailure(
        failure.sessionId,
        'The conversation could not be loaded. Try again.',
        retryable: true,
        generation: generation,
      );
      return;
    }
    if (!ref.mounted || generation != _generation) return;

    final latest = state.value;
    if (latest == null || latest.currentSessionId != failure.sessionId) return;

    if (persisted.isEmpty) {
      _publishFailure(
        failure.sessionId,
        'The last prompt is no longer available.',
        retryable: false,
        generation: generation,
      );
      return;
    }

    // Replay persisted transcript if prior attempt committed reply but failed state update.
    if (persisted.last.role == ChatRole.assistant ||
        persisted.last.id != messages.last.id) {
      state = AsyncData(
        latest.copyWith(
          messages: persisted,
          sending: false,
          clearStreaming: true,
          clearFailure: true,
        ),
      );
      return;
    }

    state = AsyncData(
      latest.copyWith(
        messages: persisted,
        sending: true,
        streamingText: '',
        clearFailure: true,
      ),
    );
    await _generateReply(
      sessionId: failure.sessionId,
      messages: persisted,
      generation: generation,
    );
  }

  /// Stops native generation and discards partial text.
  Future<void> cancelReply() async {
    final current = state.value;
    if (current == null || !current.sending) return;
    _generation++;
    _requestCanceled = true;
    final iterator = _activeIterator;
    _activeIterator = null;
    state = AsyncData(current.copyWith(sending: false, clearStreaming: true));
    await _cancelIterator(iterator);

    final active = _activeRequest;
    if (active != null) {
      try {
        await active;
      } on Object {
        // Failures are reported via chat state.
      }
    }
  }

  Future<void> _generateReply({
    required String sessionId,
    required List<ChatMessage> messages,
    required int generation,
    bool generateImage = false,
  }) async {
    if (generation != _generation) return;
    final prompt = messages.last;
    if (prompt.role != ChatRole.user) return;

    final trimmedPrompt = prompt.text.trim();
    final isSlashImage = trimmedPrompt.toLowerCase().startsWith('/image ');
    if (generateImage || isSlashImage) {
      final imagePrompt = isSlashImage
          ? trimmedPrompt.substring('/image '.length).trim()
          : trimmedPrompt;
      await _generateImageReply(
        sessionId: sessionId,
        prompt: prompt,
        imagePrompt: imagePrompt,
        sequence: _nextSequence(messages),
        generation: generation,
      );
      return;
    }

    StreamIterator<AiResponse>? iterator;
    // Hoisted so catch blocks can preserve any activity cards already emitted.
    var segments = <ChatSegment>[];
    _streamingExpandOverrides.clear();
    try {
      // Wait for persisted selection before resolving backend; runtime checks happen in factory.
      final active = await ref.read(activeModelsProvider.future);
      if (generation != _generation) return;

      final prepared = await _prepareInputs(prompt);
      final targetModelId = _resolveModelForAttachments(active, prepared.inputs);
      if (targetModelId == null || targetModelId.trim().isEmpty) {
        _publishFailure(
          sessionId,
          'No model is assigned for text generation. Assign one in Active Models.',
          retryable: false,
          generation: generation,
        );
        return;
      }
      final personalization = await ref
          .read(personalizationProvider.notifier)
          .readSettings();
      if (generation != _generation) return;
      await ref.read(toolsSyncProvider.future);
      if (generation != _generation) return;
      final request = _contextBuilder.build(
        messages,
        modelId: targetModelId,
        inputs: prepared.inputs,
        toolChoice: ToolChoiceMode.auto,
        metadata: prepared.inputs.isNotEmpty
            ? const {'multimodal_route': 'active'}
            : const {},
        lastUserTextOverride: prepared.textOverride,
        systemPrompt: personalization.buildEffectiveSystemPrompt(),
      );
      final stream = ref.read(intelligenceEngineProvider).stream(request);
      iterator = StreamIterator(stream);
      _activeIterator = iterator;

      var sawAgenticEvents = false;
      final fallbackBuffer = StringBuffer();
      final turnUsage = <String, String>{};
      final turnStopwatch = Stopwatch()..start();

      while (await iterator.moveNext()) {
        if (generation != _generation) return;
        final current = iterator.current;
        if (current.modelId.isNotEmpty) {
          final resolvedModel = active.models[current.modelId];
          final externalId = resolvedModel?.externalModelId.trim();
          turnUsage['modelId'] = (externalId != null && externalId.isNotEmpty)
              ? externalId
              : current.modelId;
          if (resolvedModel != null) {
            turnUsage['providerId'] = resolvedModel.providerId;
          }
        }
        if (current.latency.inMilliseconds > 0) {
          turnUsage['latencyMs'] = '${current.latency.inMilliseconds}';
        }
        for (final key in const [
          'promptTokens',
          'completionTokens',
          'totalTokens',
          'thoughtsTokenCount',
          'cachedTokens',
        ]) {
          final val = current.metadata[key];
          if (val != null && val.isNotEmpty) {
            turnUsage[key] = val;
          }
        }
        final rawEvents = current.providerMetadata['agentic_events'];
        if (rawEvents is List && rawEvents.isNotEmpty) {
          sawAgenticEvents = true;
          final autoExpand =
              state.value?.autoExpandUpcomingActivities ?? false;
          for (final raw in rawEvents) {
            if (raw is! Map) continue;
            segments = _applyAgenticEvent(
              segments,
              {for (final e in raw.entries) '${e.key}': e.value},
              generation: generation,
              autoExpand: autoExpand,
            );
          }
          final visibleText = _joinedTextFromSegments(segments);
          _publishStreamingTimeline(
            sessionId,
            segments: segments,
            text: visibleText,
            generation: generation,
          );
          continue;
        }

        if (sawAgenticEvents) continue;
        final text = _sanitizeVisibleText(current.text);
        if (text.isEmpty) continue;
        fallbackBuffer
          ..clear()
          ..write(text);
        _publishStreaming(sessionId, text, generation);
      }
      if (generation != _generation) return;
      turnStopwatch.stop();
      if (!turnUsage.containsKey('latencyMs')) {
        turnUsage['latencyMs'] = '${turnStopwatch.elapsedMilliseconds}';
      }
      final completionCount = int.tryParse(turnUsage['completionTokens'] ?? '');
      final latencyMs = int.tryParse(turnUsage['latencyMs'] ?? '');
      if (completionCount != null &&
          completionCount > 0 &&
          latencyMs != null &&
          latencyMs > 0) {
        final tps = completionCount / (latencyMs / 1000.0);
        turnUsage['tokensPerSec'] = tps.toStringAsFixed(1);
      }

      final finalizedSegments = sawAgenticEvents
          ? _finalizeSegments(segments)
          : const <ChatSegment>[];
      final text = sawAgenticEvents
          ? _joinedTextFromSegments(finalizedSegments).trim()
          : fallbackBuffer.toString();
      if (text.trim().isEmpty && finalizedSegments.isEmpty) {
        _publishFailure(
          sessionId,
          'The selected model returned an empty response.',
          retryable: true,
          generation: generation,
          preservedSegments: segments,
        );
        return;
      }
      await _commitReply(
        sessionId,
        text,
        generation,
        after: prompt.createdAt,
        sequence: _nextSequence(messages),
        segments: finalizedSegments,
        usage: turnUsage,
      );
    } on IntelligenceException catch (error) {
      if (generation != _generation) return;
      _publishFailure(
        sessionId,
        _failureMessageFor(error),
        retryable: _retryable(error),
        generation: generation,
        preservedSegments: segments,
      );
    } on Object {
      if (generation != _generation) return;
      _publishFailure(
        sessionId,
        'The selected model could not answer. Try again.',
        retryable: true,
        generation: generation,
        preservedSegments: segments,
      );
    } finally {
      if (identical(_activeIterator, iterator)) _activeIterator = null;
      await _cancelIterator(iterator);
      if (generation == _generation) _finishStreaming();
    }
  }

  Future<void> _generateImageReply({
    required String sessionId,
    required ChatMessage prompt,
    required String imagePrompt,
    required int sequence,
    required int generation,
  }) async {
    if (imagePrompt.isEmpty) {
      _publishFailure(
        sessionId,
        'Enter a prompt describing the image you want to generate.',
        retryable: false,
        generation: generation,
      );
      return;
    }
    try {
      final active = await ref.read(activeModelsProvider.future);
      if (generation != _generation) return;
      final imageModelId =
          active.executableSelection[AiTaskId.textToImage] ??
          active.singleModels[ModelCapability.imageGeneration];
      if (imageModelId == null || imageModelId.trim().isEmpty) {
        _publishFailure(
          sessionId,
          'No Image generation model is assigned. Assign one in Active Models.',
          retryable: false,
          generation: generation,
        );
        return;
      }
      final current = state.value;
      if (current != null && current.currentSessionId == sessionId) {
        state = AsyncData(current.copyWith(generatingImage: true));
      }
      final generated = await ref
          .read(intelligenceEngineProvider)
          .generateImage(prompt: imagePrompt, modelId: imageModelId);
      if (generation != _generation) return;

      final dir = await getApplicationDocumentsDirectory();
      final outDir = Directory('${dir.path}/generated_images');
      if (!outDir.existsSync()) outDir.createSync(recursive: true);
      final ext = generated.mimeType.contains('jpeg') ? 'jpg' : 'png';
      final file = File(
        '${outDir.path}/image_${DateTime.now().microsecondsSinceEpoch}.$ext',
      );
      await file.writeAsBytes(generated.bytes, flush: true);
      final attachment = ChatAttachment(
        id: 'gen-${DateTime.now().microsecondsSinceEpoch}',
        name: 'generated_image.$ext',
        path: file.path,
        sizeBytes: generated.bytes.length,
        kind: ChatAttachmentKind.image,
        mimeType: generated.mimeType,
      );
      await _commitReply(
        sessionId,
        '',
        generation,
        after: prompt.createdAt,
        sequence: sequence,
        attachments: [attachment],
      );
    } on IntelligenceException catch (error) {
      if (generation != _generation) return;
      _publishFailure(
        sessionId,
        _failureMessageFor(error),
        retryable: _retryable(error),
        generation: generation,
      );
    } on Object {
      if (generation != _generation) return;
      _publishFailure(
        sessionId,
        'The image could not be generated. Try again.',
        retryable: true,
        generation: generation,
      );
    } finally {
      final latest = state.value;
      if (generation == _generation &&
          latest != null &&
          latest.generatingImage) {
        state = AsyncData(
          latest.copyWith(sending: false, generatingImage: false),
        );
      }
    }
  }

  String? _resolveModelForAttachments(
    ActiveModelsState active,
    List<AiInput> inputs,
  ) {
    if (inputs.hasImage) {
      return active.executableSelection[AiTaskId.imageTextToText] ??
          active.singleModels[ModelCapability.vision] ??
          active.executableSelection[AiTaskId.textGeneration] ??
          active.singleModels[ModelCapability.text] ??
          active.multiModel?.modelId;
    }
    if (inputs.hasAudio) {
      return active.executableSelection[AiTaskId.audioUnderstanding] ??
          active.singleModels[ModelCapability.audio] ??
          active.executableSelection[AiTaskId.textGeneration] ??
          active.singleModels[ModelCapability.text] ??
          active.multiModel?.modelId;
    }
    if (inputs.hasVideo) {
      return active.executableSelection[AiTaskId.videoTextToText] ??
          active.singleModels[ModelCapability.video] ??
          active.executableSelection[AiTaskId.textGeneration] ??
          active.singleModels[ModelCapability.text] ??
          active.multiModel?.modelId;
    }
    return active.executableSelection[AiTaskId.textGeneration] ??
        active.singleModels[ModelCapability.text] ??
        active.multiModel?.modelId;
  }

  Future<({List<AiInput> inputs, String? textOverride})> _prepareInputs(
    ChatMessage prompt,
  ) async {
    if (prompt.attachments.isEmpty) {
      return (inputs: const <AiInput>[], textOverride: null);
    }
    final inputs = <AiInput>[];
    final extraText = StringBuffer();
    for (final attachment in prompt.attachments) {
      final file = File(attachment.path);
      if (!file.existsSync()) continue;
      final rawMime = attachment.mimeType;
      final mime = (rawMime != null &&
              rawMime.trim().isNotEmpty &&
              rawMime != 'application/octet-stream')
          ? normalizeMimeType(rawMime)
          : detectMimeType(path: file.path, name: attachment.name);
      if (attachment.isImage || mime.startsWith('image/')) {
        inputs.add(
          AiImageInput(
            bytes: await file.readAsBytes(),
            mimeType: mime.startsWith('image/') ? mime : 'image/png',
          ),
        );
      } else if (mime.startsWith('audio/')) {
        inputs.add(
          AiAudioInput(bytes: await file.readAsBytes(), mimeType: mime),
        );
      } else if (mime.startsWith('video/')) {
        inputs.add(
          AiVideoInput(bytes: await file.readAsBytes(), mimeType: mime),
        );
      } else if (_isTextFile(mime, attachment.name)) {
        final bytes = await file.readAsBytes();
        if (bytes.length <= 256 * 1024) {
          final decoded = utf8.decode(bytes, allowMalformed: true);
          if (extraText.isNotEmpty) extraText.writeln();
          extraText.writeln('[File: ${attachment.name}]');
          extraText.writeln(decoded);
        }
      } else {
        inputs.add(
          AiFileInput(
            bytes: await file.readAsBytes(),
            mimeType: mime,
            name: attachment.name,
          ),
        );
      }
    }
    final combinedText = extraText.isEmpty
        ? null
        : [
            if (prompt.text.trim().isNotEmpty) prompt.text.trim(),
            extraText.toString().trim(),
          ].join('\n\n');
    return (inputs: inputs, textOverride: combinedText);
  }

  static bool _isTextFile(String mime, String name) {
    if (mime.startsWith('text/')) return true;
    if (mime == 'application/json' || mime == 'application/xml') return true;
    final ext = name.split('.').last.toLowerCase();
    return const {'txt', 'md', 'json', 'csv', 'yaml', 'yml', 'log', 'dart'}
        .contains(ext);
  }

  Future<void> _commitReply(
    String sessionId,
    String text,
    int generation, {
    required DateTime after,
    required int sequence,
    List<ChatAttachment> attachments = const [],
    List<ChatSegment> segments = const [],
    Map<String, String> usage = const {},
  }) async {
    if (generation != _generation) return;

    final database = ref.read(databaseProvider);
    final replyTime = _nextTimestamp(after);
    final reply = ChatMessage(
      id: _messageId(sessionId, sequence, ChatRole.assistant),
      role: ChatRole.assistant,
      text: text,
      createdAt: replyTime,
      attachments: attachments,
      segments: segments,
    );
    await database.saveMessage(reply, sessionId: sessionId);
    try {
      await database.touchSession(sessionId, replyTime);
    } on Object {
      // The reply is persisted; a stale session timestamp is recoverable.
    }

    // Avoid orphaned reply if session was deleted while insert was in flight.
    var sessionExists = true;
    try {
      sessionExists = await database.sessionById(sessionId) != null;
    } on Object {
      // If existence cannot be checked, keep the saved reply.
    }
    if (!sessionExists) {
      await _discardMessage(database, sessionId, reply);
      return;
    }
    if (!ref.mounted || generation != _generation) return;

    List<ChatSession>? sessions;
    List<ChatSession>? archived;
    try {
      sessions = await database.allSessions();
      archived = await database.allSessions(archived: true);
    } on Object {
      // The reply is already durable; keep the current sidebar snapshot.
    }
    if (!ref.mounted || generation != _generation) return;

    final latest = state.value;
    if (latest == null) return;
    final stillOnSession = latest.currentSessionId == sessionId;
    var nextUsageMap = latest.usageByMessageId;
    if (usage.isNotEmpty) {
      nextUsageMap = {...latest.usageByMessageId, reply.id: usage};
      unawaited(_saveUsageMap(nextUsageMap));
      final providerId = usage['providerId'];
      if (providerId != null && providerId.isNotEmpty) {
        unawaited(_recordProviderUsage(providerId, ok: true));
      }
    }
    state = AsyncData(
      latest.copyWith(
        sessions: sessions ?? latest.sessions,
        archivedSessions: archived ?? latest.archivedSessions,
        messages: stillOnSession ? [...latest.messages, reply] : null,
        sending: false,
        generatingImage: false,
        clearStreaming: true,
        clearFailure: true,
        usageByMessageId: nextUsageMap,
      ),
    );
  }

  void toggleStreamingActivityExpanded(String activityId) {
    final current = state.value;
    if (current == null ||
        (!current.sending && current.streamingSegments.isEmpty)) {
      return;
    }
    var nextAutoExpand = current.autoExpandUpcomingActivities;
    final updated = <ChatSegment>[
      for (final seg in current.streamingSegments)
        if (seg.kind == ChatSegmentKind.activity &&
            seg.activity?.id == activityId)
          () {
            final nextExpanded = !seg.activity!.isExpanded;
            _streamingExpandOverrides[activityId] = nextExpanded;
            nextAutoExpand = nextExpanded;
            return ChatSegment.activity(
              seg.activity!.copyWith(isExpanded: nextExpanded),
            );
          }()
        else
          seg,
    ];
    state = AsyncData(
      current.copyWith(
        streamingSegments: updated,
        autoExpandUpcomingActivities: nextAutoExpand,
      ),
    );
  }

  String _nextSpicyLine() =>
      krithaThinkingLines[_random.nextInt(krithaThinkingLines.length)];

  List<ChatSegment> _applyAgenticEvent(
    List<ChatSegment> current,
    Map<String, dynamic> event, {
    required int generation,
    required bool autoExpand,
  }) {
    final type = event['type'] as String?;
    final list = List<ChatSegment>.from(current);

    ChatActivity ensureActiveActivity({String? spicyLine}) {
      if (list.isNotEmpty &&
          list.last.kind == ChatSegmentKind.activity &&
          list.last.activity != null &&
          !list.last.activity!.isCompleted) {
        final existing = list.last.activity!;
        if (spicyLine != null && existing.spicyLine == null) {
          final updated = existing.copyWith(spicyLine: spicyLine);
          list[list.length - 1] = ChatSegment.activity(updated);
          return updated;
        }
        return existing;
      }
      _activityCounter++;
      final created = ChatActivity(
        id: 'act-$generation-$_activityCounter',
        isExpanded: autoExpand,
        spicyLine: spicyLine,
        startedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      list.add(ChatSegment.activity(created));
      return created;
    }

    switch (type) {
      case 'thinking_delta':
        final delta = event['delta'] as String? ?? '';
        if (delta.isEmpty) return list;
        final active = ensureActiveActivity(spicyLine: _nextSpicyLine());
        final items = List<ActivityItem>.from(active.items);
        if (items.isNotEmpty &&
            items.last.kind == ActivityItemKind.thinking &&
            !items.last.isCompleted) {
          items[items.length - 1] = items.last.copyWith(
            thinkingText: '${items.last.thinkingText}$delta',
          );
        } else {
          _activityCounter++;
          items.add(
            ActivityItem(
              id: 'think-$generation-$_activityCounter',
              kind: ActivityItemKind.thinking,
              thinkingText: delta,
            ),
          );
        }
        list[list.length - 1] = ChatSegment.activity(
          active.copyWith(
            items: items,
            spicyLine: active.spicyLine ?? _nextSpicyLine(),
          ),
        );
        return list;

      case 'tool_running':
        final callId = event['callId'] as String? ?? '';
        final toolId = event['toolId'] as String? ?? '';
        final toolDisplayName =
            ref.read(toolRegistryProvider).find(toolId)?.displayName ?? '';
        final rawArgs = event['arguments'];
        final args = rawArgs is Map
            ? {for (final e in rawArgs.entries) '${e.key}': e.value}
            : const <String, dynamic>{};
        final runningStatus =
            event['runningStatus'] as String? ?? 'Calling tool: $toolId';
        final completedStatus =
            event['completedStatus'] as String? ?? 'Called tool: $toolId';
        final active = ensureActiveActivity();
        final items = [
          for (final item in active.items)
            item.kind == ActivityItemKind.thinking && !item.isCompleted
                ? item.copyWith(isCompleted: true)
                : item,
          ActivityItem(
            id: callId.isNotEmpty
                ? callId
                : 'tool-$generation-${++_activityCounter}',
            kind: ActivityItemKind.tool,
            callId: callId,
            toolId: toolId,
            toolDisplayName: toolDisplayName,
            runningStatus: runningStatus,
            completedStatus: completedStatus,
            arguments: args,
            isCompleted: false,
          ),
        ];
        list[list.length - 1] = ChatSegment.activity(
          active.copyWith(items: items),
        );
        return list;

      case 'tool_completed':
        final callId = event['callId'] as String? ?? '';
        final toolId = event['toolId'] as String? ?? '';
        final rawOut = event['output'];
        final output = rawOut is Map
            ? {for (final e in rawOut.entries) '${e.key}': e.value}
            : const <String, dynamic>{};
        final isError = event['isError'] as bool? ?? false;
        final completedStatus =
            event['completedStatus'] as String? ?? 'Called tool: $toolId';
        for (var s = list.length - 1; s >= 0; s--) {
          final seg = list[s];
          if (seg.kind != ChatSegmentKind.activity || seg.activity == null) {
            continue;
          }
          final items = List<ActivityItem>.from(seg.activity!.items);
          var updated = false;
          for (var i = items.length - 1; i >= 0; i--) {
            final item = items[i];
            if (item.kind == ActivityItemKind.tool &&
                !item.isCompleted &&
                ((callId.isNotEmpty && item.callId == callId) ||
                    item.toolId == toolId)) {
              items[i] = item.copyWith(
                output: output,
                isError: isError,
                isCompleted: true,
                completedStatus: completedStatus,
              );
              updated = true;
              break;
            }
          }
          if (updated) {
            list[s] = ChatSegment.activity(
              seg.activity!.copyWith(items: items),
            );
            break;
          }
        }
        return list;

      case 'text_delta':
        final delta = _stripToolPatternsPreserveWhitespace(
          event['delta'] as String? ?? '',
        );
        if (delta.isEmpty) return list;
        if (list.isNotEmpty &&
            list.last.kind == ChatSegmentKind.activity &&
            list.last.activity != null &&
            !list.last.activity!.isCompleted) {
          final act = list.last.activity!;
          final nowMs = DateTime.now().millisecondsSinceEpoch;
          final elapsed = act.startedAtMs != null
              ? (nowMs - act.startedAtMs!).clamp(0, 86400000)
              : act.elapsedMs;
          list[list.length - 1] = ChatSegment.activity(
            act.copyWith(
              isCompleted: true,
              elapsedMs: elapsed,
              items: [
                for (final item in act.items)
                  item.isCompleted ? item : item.copyWith(isCompleted: true),
              ],
            ),
          );
        }
        if (list.isNotEmpty && list.last.kind == ChatSegmentKind.text) {
          list[list.length - 1] = ChatSegment.text(
            '${list.last.text}$delta',
          );
        } else {
          list.add(ChatSegment.text(delta));
        }
        return list;

      default:
        return list;
    }
  }

  List<ChatSegment> _applyExpandOverrides(List<ChatSegment> segments) {
    if (_streamingExpandOverrides.isEmpty) return segments;
    return [
      for (final seg in segments)
        if (seg.kind == ChatSegmentKind.activity &&
            seg.activity != null &&
            _streamingExpandOverrides.containsKey(seg.activity!.id))
          ChatSegment.activity(
            seg.activity!.copyWith(
              isExpanded: _streamingExpandOverrides[seg.activity!.id]!,
            ),
          )
        else
          seg,
    ];
  }

  List<ChatSegment> _finalizeSegments(List<ChatSegment> segments) {
    final result = <ChatSegment>[];
    for (final seg in _applyExpandOverrides(segments)) {
      if (seg.kind == ChatSegmentKind.activity && seg.activity != null) {
        final act = seg.activity!;
        final nowMs = DateTime.now().millisecondsSinceEpoch;
        final elapsed = act.elapsedMs > 0
            ? act.elapsedMs
            : (act.startedAtMs != null
                  ? (nowMs - act.startedAtMs!).clamp(0, 86400000)
                  : 0);
        result.add(
          ChatSegment.activity(
            act.copyWith(
              isCompleted: true,
              elapsedMs: elapsed,
              items: [
                for (final item in act.items)
                  item.isCompleted ? item : item.copyWith(isCompleted: true),
              ],
            ),
          ),
        );
      } else {
        final cleaned = _sanitizeVisibleText(seg.text);
        if (cleaned.isNotEmpty) {
          result.add(ChatSegment.text(cleaned));
        }
      }
    }
    return result;
  }

  String _joinedTextFromSegments(List<ChatSegment> segments) {
    return [
      for (final seg in segments)
        if (seg.kind == ChatSegmentKind.text && seg.text.trim().isNotEmpty)
          seg.text,
    ].join('\n\n');
  }

  String _stripToolPatternsPreserveWhitespace(String text) {
    return text
        .replaceAll(
          RegExp(r'<\|tool_call\|>.*?<\|/tool_call\|>', dotAll: true),
          '',
        )
        .replaceAll(
          RegExp(r'call:[a-zA-Z0-9_.\-]+\s*\{.*?\}', dotAll: true),
          '',
        );
  }

  String _sanitizeVisibleText(String text) {
    return _stripToolPatternsPreserveWhitespace(text).trim();
  }

  void _publishStreamingTimeline(
    String sessionId, {
    required List<ChatSegment> segments,
    required String text,
    required int generation,
  }) {
    if (!ref.mounted || generation != _generation) return;
    final current = state.value;
    if (current == null || current.currentSessionId != sessionId) return;
    final merged = _applyExpandOverrides(segments);
    state = AsyncData(
      current.copyWith(
        sending: true,
        streamingSegments: List<ChatSegment>.unmodifiable(merged),
        streamingText: text,
        clearFailure: true,
      ),
    );
  }

  void _publishStreaming(String sessionId, String text, int generation) {
    if (!ref.mounted || generation != _generation) return;
    final current = state.value;
    if (current == null || current.currentSessionId != sessionId) return;
    state = AsyncData(
      current.copyWith(
        sending: true,
        streamingText: text,
        clearFailure: true,
      ),
    );
  }

  /// Publishes a failure banner. Any [preservedSegments] (e.g. already-emitted
  /// activity cards) are finalized in-place and kept visible — activities are
  /// immutable snapshots and must never disappear once shown.
  void _publishFailure(
    String sessionId,
    String message, {
    required bool retryable,
    required int generation,
    List<ChatSegment>? preservedSegments,
  }) {
    if (!ref.mounted || generation != _generation) return;
    final current = state.value;
    if (current == null || current.currentSessionId != sessionId) return;
    final kept = preservedSegments != null && preservedSegments.isNotEmpty
        ? _finalizeSegments(preservedSegments)
        : null;
    state = AsyncData(
      current.copyWith(
        sending: false,
        clearStreaming: kept == null,
        clearStreamingText: kept != null,
        streamingSegments: kept,
        autoExpandUpcomingActivities: kept != null ? false : null,
        failure: ChatFailure(
          sessionId: sessionId,
          message: message,
          retryable: retryable,
        ),
      ),
    );
  }

  void _publishCurrentFailure(String message, int generation) {
    if (!ref.mounted || generation != _generation) return;
    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        sending: false,
        clearStreaming: true,
        failure: ChatFailure(
          sessionId: current.currentSessionId ?? '',
          message: message,
          retryable: false,
        ),
      ),
    );
  }

  void _removeUnsavedUserMessage(
    String sessionId,
    ChatMessage message,
    int generation,
  ) {
    if (!ref.mounted || generation != _generation) return;
    final current = state.value;
    if (current == null || current.currentSessionId != sessionId) return;
    state = AsyncData(
      current.copyWith(
        messages: current.messages
            .where((candidate) => candidate.id != message.id)
            .toList(growable: false),
        sending: false,
        clearStreaming: true,
        failure: ChatFailure(
          sessionId: sessionId,
          message: 'The message could not be saved to local history.',
          retryable: false,
        ),
      ),
    );
  }

  void _finishStreaming() {
    if (!ref.mounted) return;
    final current = state.value;
    if (current == null || !current.sending) return;
    state = AsyncData(current.copyWith(sending: false, clearStreaming: true));
  }

  void _abortGeneration() {
    _cancelActiveGeneration();
    if (!ref.mounted) return;
    final current = state.value;
    if (current == null ||
        (!current.sending && current.streamingText == null)) {
      return;
    }
    state = AsyncData(current.copyWith(sending: false, clearStreaming: true));
  }

  void _cancelActiveGeneration() {
    _generation++;
    _requestCanceled = true;
    final iterator = _activeIterator;
    _activeIterator = null;
    if (iterator != null) unawaited(_cancelIterator(iterator));
  }

  static Future<void> _cancelIterator(
    StreamIterator<AiResponse>? iterator,
  ) async {
    try {
      await iterator?.cancel();
    } on Object {
      // Cancellation is best effort; terminal state is still cleared.
    }
  }

  static Future<void> _deleteSessionQuietly(
    AppDatabase database,
    String sessionId,
  ) async {
    try {
      await database.deleteSession(sessionId);
    } on Object {
      // Failed cleanup leaves an empty session rather than corrupting transcript.
    }
  }

  static Future<void> _discardMessage(
    AppDatabase database,
    String sessionId,
    ChatMessage message,
  ) async {
    try {
      await database.deleteMessagesFrom(sessionId, message.createdAt);
    } on Object {
      // Best effort: a failed cleanup never changes visible chat state.
    }
  }

  static Future<void> _discardMessageIfSessionMissing(
    AppDatabase database,
    String sessionId,
    ChatMessage message,
  ) async {
    try {
      if (await database.sessionById(sessionId) != null) return;
      await _discardMessage(database, sessionId, message);
    } on Object {
      // If existence cannot be checked, keep the saved message.
    }
  }

  static String _messageId(String sessionId, int sequence, ChatRole role) {
    final tag = role == ChatRole.user ? 'u' : 'a';
    return '$sessionId-${sequence.toString().padLeft(6, '0')}-$tag';
  }

  static int _nextSequence(List<ChatMessage> messages) {
    var next = 0;
    for (final message in messages) {
      final match = _messageSequence.firstMatch(message.id);
      if (match == null) continue;
      final value = int.parse(match.group(1)!) + 1;
      if (value > next) next = value;
    }
    return next;
  }

  // Keeps generated turns strictly ordered even with millisecond clock resolution.
  static DateTime _nextTimestamp(DateTime? after) {
    final now = DateTime.now();
    if (after != null && !now.isAfter(after)) {
      return after.add(const Duration(microseconds: 1));
    }
    return now;
  }

  static String _failureMessageFor(IntelligenceException error) {
    return switch (error) {
      ProviderUnavailableException(:final cause)
          when cause is UnsupportedError =>
        'This device cannot run the selected local model.',
      ProviderUnavailableException(:final message) => message,
      UnsupportedCapabilityException() =>
        'The selected model cannot handle this request.',
      UnsupportedTaskException() =>
        'The selected task is not available in this build.',
      InvalidRequestException() =>
        'This prompt could not be sent to the selected model.',
      InferenceFailedException(:final message) =>
        message.trim().isNotEmpty
            ? message
            : 'The selected model could not finish the reply. Try again.',
    };
  }

  static bool _retryable(IntelligenceException error) {
    return switch (error) {
      ProviderUnavailableException(:final cause)
          when cause is UnsupportedError =>
        false,
      UnsupportedCapabilityException() ||
      UnsupportedTaskException() ||
      InvalidRequestException() => false,
      ProviderUnavailableException() || InferenceFailedException() => true,
    };
  }

  Future<void> renameSession(String id, String title) async {
    final trimmed = title.trim();
    if (trimmed.isEmpty) return;
    await ref.read(databaseProvider).renameSession(id, trimmed);
    await _refreshSessions();
  }

  Future<void> togglePinned(String id) async {
    final current = state.value;
    if (current == null) return;
    final session = _findSession(current, id);
    if (session == null) return;
    await ref.read(databaseProvider).setSessionPinned(id, !session.pinned);
    await _refreshSessions();
  }

  Future<void> archiveSession(String id) async {
    final database = ref.read(databaseProvider);
    if (state.value?.currentSessionId == id) _abortGeneration();
    await database.setSessionArchived(id, true);

    final latest = state.value;
    if (latest?.currentSessionId != id) {
      await _refreshSessions();
      return;
    }

    final epoch = ++_sessionEpoch;
    final sessions = await database.allSessions();
    final archived = await database.allSessions(archived: true);
    final next = _mostRecentId(sessions);
    final messages = next == null
        ? const <ChatMessage>[]
        : await database.messagesForSession(next);
    if (!ref.mounted) return;
    if (epoch != _sessionEpoch) {
      await _refreshSessions();
      return;
    }

    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        sessions: sessions,
        archivedSessions: archived,
        currentSessionId: next,
        messages: messages,
        clearCurrentSession: next == null,
        sending: false,
        clearStreaming: true,
        clearFailure: true,
      ),
    );
  }

  Future<void> restoreSession(String id) async {
    await ref.read(databaseProvider).setSessionArchived(id, false);
    await _refreshSessions();
  }

  Future<void> deleteSession(String id) async {
    final database = ref.read(databaseProvider);
    if (state.value?.currentSessionId == id) _abortGeneration();
    await database.deleteSession(id);

    final latest = state.value;
    if (latest?.currentSessionId != id) {
      await _refreshSessions();
      return;
    }

    final epoch = ++_sessionEpoch;
    final sessions = await database.allSessions();
    final archived = await database.allSessions(archived: true);
    final next = _mostRecentId(sessions);
    final messages = next == null
        ? const <ChatMessage>[]
        : await database.messagesForSession(next);
    if (!ref.mounted) return;
    if (epoch != _sessionEpoch) {
      await _refreshSessions();
      return;
    }

    final current = state.value;
    if (current == null) return;
    state = AsyncData(
      current.copyWith(
        sessions: sessions,
        archivedSessions: archived,
        currentSessionId: next,
        messages: messages,
        clearCurrentSession: next == null,
        sending: false,
        clearStreaming: true,
        clearFailure: true,
      ),
    );
  }

  /// Wipes every conversation for settings reset; does not recreate fixtures.
  Future<void> clearHistory() async {
    final epoch = ++_sessionEpoch;
    _abortGeneration();
    final database = ref.read(databaseProvider);
    await database.resetAll();
    final loaded = await _load(selectMostRecent: true);
    if (!ref.mounted || epoch != _sessionEpoch) return;
    state = AsyncData(loaded);
  }

  Future<void> _refreshSessions() async {
    final epoch = ++_refreshEpoch;
    final database = ref.read(databaseProvider);
    final sessions = await database.allSessions();
    final archived = await database.allSessions(archived: true);
    if (!ref.mounted || epoch != _refreshEpoch) return;
    final latest = state.value;
    if (latest == null) return;
    state = AsyncData(
      latest.copyWith(sessions: sessions, archivedSessions: archived),
    );
  }

  ChatSession? _findSession(ChatState state, String id) {
    for (final session in [...state.sessions, ...state.archivedSessions]) {
      if (session.id == id) return session;
    }
    return null;
  }

  static String _titleFor(String text, List<ChatAttachment> attachments) {
    final cleaned = text.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned.isEmpty) {
      final hasAudio = attachments.any(
        (attachment) => attachment.mimeType?.startsWith('audio/') ?? false,
      );
      return hasAudio ? 'Voice note' : 'Attachment';
    }
    const limit = 48;
    if (cleaned.length <= limit) return cleaned;
    return '${cleaned.substring(0, limit).trimRight()}…';
  }
}
