import 'dart:convert';
import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:path_provider/path_provider.dart';

import '../models/chat_activity.dart';
import '../models/chat_attachment.dart';
import '../models/chat_message.dart';
import '../models/chat_session.dart';
import '../models/model_record.dart';
import '../features/intelligence/models/ai_request.dart';
import '../features/intelligence/models/task_registry.dart';

part 'app_database.g.dart';

/// Provider UUID of the seeded local LiteRT-LM provider.
const localLitertlmProviderId = '11111111-1111-1111-1111-111111111101';

// Deterministic model UUID for the locked EmbeddingGemma system model.
const lockedEmbeddingGemmaModelId = '22222222-2222-2222-2222-222222222201';

/// Stable UUIDs of every provider seeded at database creation time.
const defaultProviderIds = {
  '11111111-1111-1111-1111-111111111101', // local-litertlm
  '11111111-1111-1111-1111-111111111102', // google-gemini
  '11111111-1111-1111-1111-111111111103', // anthropic
  '11111111-1111-1111-1111-111111111104', // xai
  '11111111-1111-1111-1111-111111111105', // mistral
  '11111111-1111-1111-1111-111111111106', // openai
  '11111111-1111-1111-1111-111111111107', // openrouter
};

@DataClassName('SessionRow')
class ChatSessions extends Table {
  TextColumn get id => text()();
  TextColumn get title => text()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();
  BoolColumn get pinned => boolean().withDefault(const Constant(false))();
  BoolColumn get archived => boolean().withDefault(const Constant(false))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class ChatEntries extends Table {
  TextColumn get id => text()();
  TextColumn get sessionId => text().withDefault(const Constant(''))();
  TextColumn get role => text()();
  TextColumn get content => text()();
  DateTimeColumn get createdAt => dateTime()();
  TextColumn get attachmentsJson => text().withDefault(const Constant('[]'))();
  TextColumn get segmentsJson => text().withDefault(const Constant('[]'))();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

/// Per-action user choices, e.g. suppressed confirmation prompts.
@DataClassName('ActionPreferenceRow')
class ActionPreferences extends Table {
  TextColumn get actionKey => text()();
  TextColumn get value => text()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {actionKey};
}

/// Providers executing models: default providers seeded by Kritha and custom
/// OpenAI-compatible providers added by the user.
@DataClassName('ProviderRow')
class Providers extends Table {
  TextColumn get id => text()();
  TextColumn get alias => text()();
  TextColumn get baseUrl => text().nullable()();
  TextColumn get apiKey => text().nullable()();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [{alias}];
}

class Models extends Table {
  TextColumn get id => text()();
  TextColumn get providerId => text().references(Providers, #id)();
  TextColumn get externalModelId => text()();
  TextColumn get displayName => text()();
  TextColumn get parentModelId => text().nullable().references(Models, #id)();
  TextColumn get suffix => text().nullable()();
  TextColumn get publisher => text().nullable()();
  TextColumn get metadataJson => text().withDefault(const Constant('{}'))();
  TextColumn get taskJson => text().withDefault(const Constant('[]'))();
  BoolColumn get isSystemLocked => boolean().withDefault(const Constant(false))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {providerId, externalModelId, suffix},
  ];
}

class ModelArtifacts extends Table {
  TextColumn get id => text()();
  TextColumn get modelId => text().references(Models, #id)();
  TextColumn get externalPath => text()();
  TextColumn get kind => text().withDefault(const Constant('other'))();
  TextColumn get sourceType =>
      text().withDefault(const Constant('repository'))();
  TextColumn get targetPath => text().nullable()();
  TextColumn get format => text().nullable()();
  IntColumn get sizeBytes => integer().nullable()();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  IntColumn get position => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

class ModelSettings extends Table {
  TextColumn get id => text()();
  TextColumn get modelId => text().references(Models, #id)();
  IntColumn get version => integer().withDefault(const Constant(1))();
  TextColumn get optionsJson => text().withDefault(const Constant('{}'))();
  TextColumn get overridesJson => text().withDefault(const Constant('{}'))();
  IntColumn get maxThinkingTokens => integer().nullable()();
  TextColumn get thinkingConfigJson =>
      text().withDefault(const Constant('{}'))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DataClassName('ModelArtifactOverrideRow')
class ModelArtifactOverrides extends Table {
  TextColumn get id => text()();
  TextColumn get variantId => text().references(Models, #id)();
  TextColumn get baseArtifactId => text().references(ModelArtifacts, #id)();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [
    {variantId, baseArtifactId},
  ];
}

@DataClassName('CustomToolRow')
class CustomTools extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get description => text()();
  TextColumn get parametersJson => text().withDefault(const Constant('{}'))();
  TextColumn get endpointOrAction => text().withDefault(const Constant(''))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};

  @override
  List<Set<Column>> get uniqueKeys => [{name}];
}

@DataClassName('ToolRow')
class Tools extends Table {
  TextColumn get id => text()();
  TextColumn get displayName => text()();
  TextColumn get description => text()();
  TextColumn get parametersJson => text().withDefault(const Constant('{}'))();
  TextColumn get commonCommandsJson =>
      text().withDefault(const Constant('[]'))();
  BoolColumn get isAbstract => boolean().withDefault(const Constant(true))();
  BoolColumn get isBuiltIn => boolean().withDefault(const Constant(false))();
  BoolColumn get isInternal => boolean().withDefault(const Constant(false))();
  BoolColumn get enabled => boolean().withDefault(const Constant(true))();
  TextColumn get regexPattern => text().nullable()();
  TextColumn get actionType =>
      text().withDefault(const Constant('native'))();
  TextColumn get actionConfigJson => text().nullable()();
  TextColumn get embeddingContentHash => text().nullable()();
  TextColumn get runningStatus => text().nullable()();
  TextColumn get completedStatus => text().nullable()();
  IntColumn get priority => integer().withDefault(const Constant(0))();
  DateTimeColumn get createdAt => dateTime()();
  DateTimeColumn get updatedAt => dateTime()();

  @override
  Set<Column<Object>> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    ChatSessions,
    ChatEntries,
    ActionPreferences,
    Providers,
    Models,
    ModelArtifacts,
    ModelArtifactOverrides,
    ModelSettings,
    CustomTools,
    Tools,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.executor);

  /// File-backed database in the app documents directory.
  AppDatabase.open()
    : super(
        LazyDatabase(() async {
          final directory = await getApplicationDocumentsDirectory();
          final file = File('${directory.path}/kritha.sqlite');
          return NativeDatabase.createInBackground(file);
        }),
      );

  @override
  int get schemaVersion => 13;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (migrator) async {
      await migrator.createAll();
      await seedDefaultProviders();
    },
    onUpgrade: (migrator, from, to) async {
      if (from < 2) {
        await migrator.addColumn(chatEntries, chatEntries.attachmentsJson);
      }
      if (from < 3) {
        await migrator.createTable(chatSessions);
        await migrator.addColumn(chatEntries, chatEntries.sessionId);
      }
      if (from < 5) {
        await migrator.createTable(actionPreferences);
      }
      if (from < 8) {
        await migrator.deleteTable('models');
        await migrator.deleteTable('model_artifacts');
        await migrator.deleteTable('model_settings');
        await migrator.createTable(providers);
        await migrator.createTable(models);
        await migrator.createTable(modelArtifacts);
        await migrator.createTable(modelSettings);
        await seedDefaultProviders();
      }
      if (from < 9) {
        await migrator.createTable(customTools);
      }
      if (from < 10) {
        await migrator.addColumn(models, models.isSystemLocked);
        await migrator.createTable(modelArtifactOverrides);
      }
      if (from < 11) {
        await migrator.createTable(tools);
        await customStatement(
          'INSERT OR IGNORE INTO tools (id, display_name, description, parameters_json, common_commands_json, is_abstract, is_built_in, is_internal, enabled, action_type, action_config_json, priority, created_at, updated_at) '
          "SELECT name, name, description, parameters_json, '[]', 1, 0, 0, enabled, 'http_webhook', json_object('action', endpoint_or_action), 0, created_at, updated_at FROM custom_tools",
        );
      } else if (from < 12) {
        await migrator.addColumn(tools, tools.isAbstract);
        await migrator.addColumn(tools, tools.isInternal);
        await migrator.addColumn(tools, tools.regexPattern);
        await migrator.addColumn(tools, tools.actionType);
        await migrator.addColumn(tools, tools.priority);
        await customStatement(
          'UPDATE tools SET is_abstract = CASE WHEN is_deterministic = 1 THEN 0 ELSE 1 END',
        );
      }
      if (from < 13) {
        await migrator.addColumn(tools, tools.runningStatus);
        await migrator.addColumn(tools, tools.completedStatus);
        await migrator.addColumn(chatEntries, chatEntries.segmentsJson);
      }
    },
    beforeOpen: (details) async {
      await seedDefaultProviders();
    },
  );

  // Providers

  Future<List<ProviderRow>> allProviders() async {
    final rows = await (select(
      providers,
    )..orderBy([(row) => OrderingTerm.asc(row.alias)])).get();
    return rows;
  }

  Future<ProviderRow?> providerById(String id) async {
    final row = await (select(
      providers,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    return row;
  }

  Future<ProviderRow?> providerByAlias(String alias) async {
    final row = await (select(
      providers,
    )..where((row) => row.alias.equals(alias))).getSingleOrNull();
    return row;
  }

  Future<bool> providerAliasTaken(
    String alias, {
    String? excludingProviderId,
  }) async {
    final rows = await (select(providers)
          ..where((row) => row.alias.equals(alias)))
        .get();
    if (excludingProviderId == null) return rows.isNotEmpty;
    return rows.any((row) => row.id != excludingProviderId);
  }

  Future<void> saveProvider(ProviderRow provider) async {
    await into(providers).insertOnConflictUpdate(
      ProvidersCompanion.insert(
        id: provider.id,
        alias: provider.alias,
        baseUrl: Value(provider.baseUrl),
        apiKey: Value(provider.apiKey),
        createdAt: provider.createdAt,
        updatedAt: provider.updatedAt,
      ),
    );
  }

  Future<void> updateProviderAlias(String id, String alias) async {
    await (update(providers)..where((row) => row.id.equals(id))).write(
      ProvidersCompanion(alias: Value(alias), updatedAt: Value(DateTime.now())),
    );
  }

  Future<void> updateProviderConfig(
    String id, {
    String? baseUrl,
    String? apiKey,
  }) async {
    await (update(providers)..where((row) => row.id.equals(id))).write(
      ProvidersCompanion(
        baseUrl: Value(baseUrl),
        apiKey: Value(apiKey),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteProvider(String id) async {
    await (delete(providers)..where((row) => row.id.equals(id))).go();
  }

  // Custom tools

  Future<List<CustomToolRow>> allCustomTools() async {
    return (select(
      customTools,
    )..orderBy([(row) => OrderingTerm.asc(row.name)])).get();
  }

  Future<void> saveCustomTool(CustomToolRow tool) async {
    await into(customTools).insertOnConflictUpdate(
      CustomToolsCompanion.insert(
        id: tool.id,
        name: tool.name,
        description: tool.description,
        parametersJson: Value(tool.parametersJson),
        endpointOrAction: Value(tool.endpointOrAction),
        enabled: Value(tool.enabled),
        createdAt: tool.createdAt,
        updatedAt: tool.updatedAt,
      ),
    );
  }

  Future<void> deleteCustomTool(String id) async {
    await (delete(customTools)..where((row) => row.id.equals(id))).go();
  }

  // Unified tools table

  Future<List<ToolRow>> allTools() async {
    return (select(
      tools,
    )..orderBy([(row) => OrderingTerm.asc(row.displayName)])).get();
  }

  Future<List<ToolRow>> enabledTools() async {
    return (select(tools)
          ..where((row) => row.enabled.equals(true))
          ..orderBy([(row) => OrderingTerm.asc(row.displayName)]))
        .get();
  }

  Future<ToolRow?> toolById(String id) async {
    return (select(tools)..where((row) => row.id.equals(id))).getSingleOrNull();
  }

  void _validateToolRow(ToolRow tool) {
    final decoded = _decodeList(tool.commonCommandsJson);
    final commands = [
      for (final item in decoded)
        if (item is String && item.trim().isNotEmpty) item.trim(),
    ];
    if (!tool.isAbstract && (commands.isEmpty || commands.length > 10)) {
      throw const FormatException(
        'Deterministic tools require between 1 and 10 common commands.',
      );
    }
    if (tool.isAbstract && commands.length > 10) {
      throw const FormatException(
        'Abstract tools allow at most 10 common commands.',
      );
    }
  }

  ToolsCompanion _toolCompanion(ToolRow tool) {
    return ToolsCompanion.insert(
      id: tool.id,
      displayName: tool.displayName,
      description: tool.description,
      parametersJson: Value(tool.parametersJson),
      commonCommandsJson: Value(tool.commonCommandsJson),
      isAbstract: Value(tool.isAbstract),
      isBuiltIn: Value(tool.isBuiltIn),
      isInternal: Value(tool.isInternal),
      enabled: Value(tool.enabled),
      regexPattern: Value(tool.regexPattern),
      actionType: Value(tool.actionType),
      actionConfigJson: Value(tool.actionConfigJson),
      embeddingContentHash: Value(tool.embeddingContentHash),
      runningStatus: Value(tool.runningStatus),
      completedStatus: Value(tool.completedStatus),
      priority: Value(tool.priority),
      createdAt: tool.createdAt,
      updatedAt: tool.updatedAt,
    );
  }

  Future<void> saveTool(ToolRow tool) async {
    _validateToolRow(tool);
    await into(tools).insertOnConflictUpdate(_toolCompanion(tool));
  }

  Future<void> saveToolsBatch(List<ToolRow> rows) async {
    if (rows.isEmpty) return;
    for (final tool in rows) {
      _validateToolRow(tool);
    }
    await batch((b) {
      b.insertAllOnConflictUpdate(tools, [
        for (final tool in rows) _toolCompanion(tool),
      ]);
    });
  }

  Future<void> setToolEnabled(String id, bool enabled) async {
    await (update(tools)..where((row) => row.id.equals(id))).write(
      ToolsCompanion(
        enabled: Value(enabled),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> updateToolEmbeddingHash(String id, String? hash) async {
    await (update(tools)..where((row) => row.id.equals(id))).write(
      ToolsCompanion(
        embeddingContentHash: Value(hash),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<void> deleteTool(String id) async {
    final existing = await toolById(id);
    if (existing != null && existing.isBuiltIn) {
      throw StateError('Built-in tools cannot be deleted.');
    }
    await (delete(tools)..where((row) => row.id.equals(id))).go();
  }

  /// Seeds the default providers shipped by Kritha with stable UUIDs.
  /// Called once when the providers table is created.
  Future<void> seedDefaultProviders() async {
    final now = DateTime.now();
    final companions = <ProvidersCompanion>[
      ProvidersCompanion.insert(
        id: '11111111-1111-1111-1111-111111111101',
        alias: 'local-litertlm',
        baseUrl: const Value.absent(),
        apiKey: const Value.absent(),
        createdAt: now,
        updatedAt: now,
      ),
      ProvidersCompanion.insert(
        id: '11111111-1111-1111-1111-111111111102',
        alias: 'google-gemini',
        baseUrl: Value('https://generativelanguage.googleapis.com/v1beta'),
        apiKey: const Value.absent(),
        createdAt: now,
        updatedAt: now,
      ),
      ProvidersCompanion.insert(
        id: '11111111-1111-1111-1111-111111111103',
        alias: 'anthropic',
        baseUrl: Value('https://api.anthropic.com/v1'),
        apiKey: const Value.absent(),
        createdAt: now,
        updatedAt: now,
      ),
      ProvidersCompanion.insert(
        id: '11111111-1111-1111-1111-111111111104',
        alias: 'xai',
        baseUrl: Value('https://api.x.ai/v1'),
        apiKey: const Value.absent(),
        createdAt: now,
        updatedAt: now,
      ),
      ProvidersCompanion.insert(
        id: '11111111-1111-1111-1111-111111111105',
        alias: 'mistral',
        baseUrl: Value('https://api.mistral.ai/v1'),
        apiKey: const Value.absent(),
        createdAt: now,
        updatedAt: now,
      ),
      ProvidersCompanion.insert(
        id: '11111111-1111-1111-1111-111111111106',
        alias: 'openai',
        baseUrl: Value('https://api.openai.com/v1'),
        apiKey: const Value.absent(),
        createdAt: now,
        updatedAt: now,
      ),
      ProvidersCompanion.insert(
        id: '11111111-1111-1111-1111-111111111107',
        alias: 'openrouter',
        baseUrl: Value('https://openrouter.ai/api/v1'),
        apiKey: const Value.absent(),
        createdAt: now,
        updatedAt: now,
      ),
    ];
    await transaction(() async {
      for (final companion in companions) {
        await into(providers).insertOnConflictUpdate(companion);
      }
    });
  }

  // Chat

  Future<List<ChatMessage>> allMessages() async {
    final rows =
        await (select(chatEntries)..orderBy([
              (row) => OrderingTerm.asc(row.createdAt),
              (row) => OrderingTerm.asc(row.id),
            ]))
            .get();
    return [for (final row in rows) _mapMessage(row)];
  }

  Future<List<ChatMessage>> messagesForSession(String sessionId) async {
    final rows = await (select(chatEntries)
          ..where((row) => row.sessionId.equals(sessionId))
          ..orderBy([
            (row) => OrderingTerm.asc(row.createdAt),
            (row) => OrderingTerm.asc(row.id),
          ]))
        .get();
    return [for (final row in rows) _mapMessage(row)];
  }

  Future<List<ChatSession>> allSessions({bool archived = false}) async {
    final rows = await (select(
      chatSessions,
    )..where((row) => row.archived.equals(archived))).get();
    final sessions = [for (final row in rows) _mapSession(row)];
    sessions.sort((a, b) {
      if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
      return b.updatedAt.compareTo(a.updatedAt);
    });
    return sessions;
  }

  Future<ChatSession?> sessionById(String id) async {
    final row = await (select(
      chatSessions,
    )..where((row) => row.id.equals(id))).getSingleOrNull();
    return row == null ? null : _mapSession(row);
  }

  Future<void> saveSession(ChatSession session) {
    return into(chatSessions).insertOnConflictUpdate(
      ChatSessionsCompanion.insert(
        id: session.id,
        title: session.title,
        createdAt: session.createdAt,
        updatedAt: session.updatedAt,
        pinned: Value(session.pinned),
        archived: Value(session.archived),
      ),
    );
  }

  Future<void> renameSession(String id, String title) {
    return (update(chatSessions)..where((row) => row.id.equals(id))).write(
      ChatSessionsCompanion(title: Value(title)),
    );
  }

  Future<void> setSessionPinned(String id, bool pinned) {
    return (update(chatSessions)..where((row) => row.id.equals(id))).write(
      ChatSessionsCompanion(pinned: Value(pinned)),
    );
  }

  Future<void> setSessionArchived(String id, bool archived) {
    return (update(chatSessions)..where((row) => row.id.equals(id))).write(
      ChatSessionsCompanion(archived: Value(archived)),
    );
  }

  Future<void> touchSession(String id, DateTime updatedAt) {
    return (update(chatSessions)..where((row) => row.id.equals(id))).write(
      ChatSessionsCompanion(updatedAt: Value(updatedAt)),
    );
  }

  Future<void> deleteSession(String id) async {
    await transaction(() async {
      await (delete(
        chatEntries,
      )..where((row) => row.sessionId.equals(id))).go();
      await (delete(chatSessions)..where((row) => row.id.equals(id))).go();
    });
  }

  Future<int> countSessions() async {
    final count = chatSessions.id.count();
    final query = selectOnly(chatSessions)..addColumns([count]);
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  Future<int> countMessagesInSession(String sessionId) async {
    final count = chatEntries.id.count();
    final query = selectOnly(chatEntries)
      ..where(chatEntries.sessionId.equals(sessionId))
      ..addColumns([count]);
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  Future<void> saveMessage(ChatMessage message, {String sessionId = ''}) {
    return into(chatEntries).insertOnConflictUpdate(
      ChatEntriesCompanion.insert(
        id: message.id,
        sessionId: Value(sessionId),
        role: message.role.name,
        content: message.text,
        createdAt: message.createdAt,
        attachmentsJson: Value(_encodeAttachments(message.attachments)),
        segmentsJson: Value(_encodeSegments(message.segments)),
      ),
    );
  }

  Future<void> deleteMessagesFrom(String sessionId, DateTime from) {
    return (delete(chatEntries)..where(
          (row) =>
              row.sessionId.equals(sessionId) &
              row.createdAt.isBiggerOrEqualValue(from),
        ))
        .go();
  }

  Future<void> deleteMessagesFromId(String sessionId, String messageId) async {
    await transaction(() async {
      final messages = await messagesForSession(sessionId);
      final index = messages.indexWhere((message) => message.id == messageId);
      if (index < 0) return;
      final ids = [
        for (var i = index; i < messages.length; i++) messages[i].id,
      ];
      await (delete(
            chatEntries,
          )..where((row) => row.sessionId.equals(sessionId) & row.id.isIn(ids)))
          .go();
    });
  }

  Future<int> countMessages() async {
    final count = chatEntries.id.count();
    final query = selectOnly(chatEntries)..addColumns([count]);
    final row = await query.getSingle();
    return row.read(count) ?? 0;
  }

  /// Seeds fixture conversation on fresh installs.
  Future<void> seedIfEmpty(Iterable<ChatMessage> messages) async {
    if (await countMessages() > 0 || await countSessions() > 0) {
      return;
    }
    final list = messages.toList();
    if (list.isEmpty) return;

    const sessionId = 'softmax';
    final session = ChatSession(
      id: sessionId,
      title: 'Softmax & attention',
      createdAt: list.first.createdAt,
      updatedAt: list.last.createdAt,
    );
    await saveSession(session);
    await batch((batch) {
      batch.insertAll(chatEntries, [
        for (final message in list)
          ChatEntriesCompanion.insert(
            id: message.id,
            sessionId: const Value(sessionId),
            role: message.role.name,
            content: message.text,
            createdAt: message.createdAt,
            attachmentsJson: Value(_encodeAttachments(message.attachments)),
            segmentsJson: Value(_encodeSegments(message.segments)),
          ),
      ]);
    });
  }

  /// Migrates pre-v3 messages to an adopted session.
  Future<String?> adoptOrphanMessages() async {
    final orphans = await (select(
      chatEntries,
    )..where((row) => row.sessionId.equals(''))).get();
    if (orphans.isEmpty) return null;

    final existing = [
      ...await allSessions(archived: true),
      ...await allSessions(),
    ];
    if (existing.isNotEmpty) {
      final target = existing.first.id;
      await (update(chatEntries)..where((row) => row.sessionId.equals('')))
          .write(ChatEntriesCompanion(sessionId: Value(target)));
      return target;
    }

    const sessionId = 'earlier-conversation';
    final session = ChatSession(
      id: sessionId,
      title: 'Earlier conversation',
      createdAt: orphans.first.createdAt,
      updatedAt: orphans.last.createdAt,
    );
    await saveSession(session);
    await (update(chatEntries)..where((row) => row.sessionId.equals(''))).write(
      ChatEntriesCompanion(sessionId: const Value(sessionId)),
    );
    return sessionId;
  }

  Future<void> clearHistory() => delete(chatEntries).go();

  /// Removes every conversation and message for settings reset.
  Future<void> resetAll() async {
    await transaction(() async {
      await delete(chatEntries).go();
      await delete(chatSessions).go();
    });
  }

  // Models

  Future<List<ModelRecord>> allModelRecords() async {
    final rows = await (select(
      models,
    )..orderBy([(row) => OrderingTerm.asc(row.displayName)])).get();
    return [for (final row in rows) _mapModelRecord(row)];
  }

  Future<ModelRecord?> modelRecordById(String id) async {
    final row = await (select(
      models,
    )..where((item) => item.id.equals(id))).getSingleOrNull();
    return row == null ? null : _mapModelRecord(row);
  }

  /// Finds an existing model by provider and external id to preserve its
  /// stable internal UUID across rediscovery.
  Future<ModelRecord?> modelRecordByProviderAndExternal(
    String providerId,
    String externalModelId,
  ) async {
    final row =
        await (select(models)..where(
              (item) =>
                  item.providerId.equals(providerId) &
                  item.externalModelId.equals(externalModelId),
            ))
            .getSingleOrNull();
    return row == null ? null : _mapModelRecord(row);
  }

  Future<void> deleteArtifactsForModel(String modelId) async {
    await (delete(
      modelArtifacts,
    )..where((row) => row.modelId.equals(modelId))).go();
  }

  Future<void> deleteModelRecord(String id, {bool allowSystemLocked = false}) async {
    final existing = await modelRecordById(id);
    if (existing != null && existing.isSystemLocked && !allowSystemLocked) {
      throw StateError('System-locked models cannot be deleted.');
    }
    await transaction(() async {
      final children = await childModelsOf(id);
      for (final child in children) {
        await _deleteSingleModelRows(child.id);
      }
      await _deleteSingleModelRows(id);
    });
  }

  Future<void> _deleteSingleModelRows(String id) async {
    await (delete(
      modelArtifactOverrides,
    )..where((row) => row.variantId.equals(id))).go();
    await deleteArtifactsForModel(id);
    await (delete(
      modelSettings,
    )..where((row) => row.modelId.equals(id))).go();
    await (delete(models)..where((row) => row.id.equals(id))).go();
  }

  Future<void> deleteModelsForProvider(String providerId) async {
    final modelsToDelete = await (select(models)
          ..where((row) => row.providerId.equals(providerId)))
        .get();
    for (final row in modelsToDelete) {
      await deleteModelRecord(row.id);
    }
  }

  Future<void> updateModelSuffix(String modelId, String suffix) async {
    final model = await modelRecordById(modelId);
    if (model == null || model.parentModelId == null) {
      throw const FormatException('Only a variant model can have a suffix');
    }
    final validated = validateModelSuffix(suffix);
    final siblings = await childModelsOf(model.parentModelId!);
    if (siblings.any(
      (item) => item.id != modelId && item.suffix == validated,
    )) {
      throw const FormatException(
        'Variant suffix already exists for this model',
      );
    }
    await (update(models)..where((row) => row.id.equals(modelId))).write(
      ModelsCompanion(
        suffix: Value(validated),
        updatedAt: Value(DateTime.now()),
      ),
    );
  }

  Future<List<ModelRecord>> childModelsOf(String parentModelId) async {
    final rows =
        await (select(models)
              ..where((row) => row.parentModelId.equals(parentModelId))
              ..orderBy([(row) => OrderingTerm.asc(row.suffix)]))
            .get();
    return [for (final row in rows) _mapModelRecord(row)];
  }

  Future<ModelRecord?> baseModelFor(String modelId) async {
    final model = await modelRecordById(modelId);
    if (model == null) return null;
    return model.parentModelId == null
        ? model
        : modelRecordById(model.parentModelId!);
  }

  /// Own and inherited artifacts without duplicating inherited rows.
  Future<List<ResolvedModelArtifact>> artifactsForModel(String modelId) async {
    final model = await modelRecordById(modelId);
    if (model == null) return const [];
    final own = await _ownArtifacts(model.id);
    if (model.parentModelId == null) {
      return [
        for (final artifact in own)
          ResolvedModelArtifact(
            record: artifact,
            ownerModelId: model.id,
            inherited: false,
            ownerSuffix: model.suffix,
            storageKey: model.externalModelId,
          ),
      ];
    }
    final parent = await modelRecordById(model.parentModelId!);
    if (parent == null) {
      return [
        for (final artifact in own)
          ResolvedModelArtifact(
            record: artifact,
            ownerModelId: model.id,
            inherited: false,
            ownerSuffix: model.suffix,
            storageKey: model.externalModelId,
          ),
      ];
    }
    final inherited = await _ownArtifacts(parent.id);
    final overrideRows = await (select(
      modelArtifactOverrides,
    )..where((row) => row.variantId.equals(model.id))).get();
    final overrides = {
      for (final row in overrideRows) row.baseArtifactId: row.enabled,
    };
    return [
      for (final artifact in inherited)
        ResolvedModelArtifact(
          record: ModelArtifactRecord(
            id: artifact.id,
            modelId: artifact.modelId,
            externalPath: artifact.externalPath,
            kind: artifact.kind,
            sourceType: artifact.sourceType,
            targetPath: artifact.targetPath,
            format: artifact.format,
            sizeBytes: artifact.sizeBytes,
            enabled: overrides[artifact.id] ?? artifact.enabled,
            position: artifact.position,
            createdAt: artifact.createdAt,
            updatedAt: artifact.updatedAt,
          ),
          ownerModelId: parent.id,
          inherited: true,
          ownerSuffix: parent.suffix,
          storageKey: parent.externalModelId,
        ),
      for (final artifact in own)
        ResolvedModelArtifact(
          record: artifact,
          ownerModelId: model.id,
          inherited: false,
          ownerSuffix: model.suffix,
          storageKey: model.externalModelId,
        ),
    ];
  }

  Future<void> setVariantArtifactOverride(
    String variantId,
    String baseArtifactId,
    bool enabled,
  ) async {
    await into(modelArtifactOverrides).insertOnConflictUpdate(
      ModelArtifactOverridesCompanion.insert(
        id: '$variantId::$baseArtifactId',
        variantId: variantId,
        baseArtifactId: baseArtifactId,
        enabled: Value(enabled),
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<int> countOverridesForBaseArtifact(String baseArtifactId) async {
    final rows = await (select(
      modelArtifactOverrides,
    )..where((row) => row.baseArtifactId.equals(baseArtifactId))).get();
    return rows.length;
  }

  Future<void> deleteOverridesForBaseArtifact(String baseArtifactId) async {
    await (delete(
      modelArtifactOverrides,
    )..where((row) => row.baseArtifactId.equals(baseArtifactId))).go();
  }

  Future<List<ModelArtifactRecord>> _ownArtifacts(String modelId) async {
    final rows =
        await (select(modelArtifacts)
              ..where((row) => row.modelId.equals(modelId))
              ..orderBy([
                (row) => OrderingTerm.asc(row.position),
                (row) => OrderingTerm.asc(row.id),
              ]))
            .get();
    return [for (final row in rows) _mapModelArtifact(row)];
  }

  Future<ModelSettingsRecord?> modelSettingsFor(String modelId) async {
    final row = await (select(
      modelSettings,
    )..where((item) => item.modelId.equals(modelId))).getSingleOrNull();
    return row == null ? null : _mapModelSettings(row);
  }

  Future<void> saveModelRecord(ModelRecord model) async {
    _validateModelIdentity(model);
    await _validateVariant(model);
    await into(models).insertOnConflictUpdate(_modelCompanion(model));
  }

  /// Upserts the model and replaces its own artifact rows atomically.
  Future<void> saveModelWithArtifacts(
    ModelRecord model,
    List<ModelArtifactRecord> artifacts,
  ) async {
    _validateModelIdentity(model);
    await _validateVariant(model);
    await transaction(() async {
      await into(models).insertOnConflictUpdate(_modelCompanion(model));
      await (delete(
        modelArtifacts,
      )..where((row) => row.modelId.equals(model.id))).go();
      for (final artifact in artifacts) {
        await into(modelArtifacts)
            .insertOnConflictUpdate(_artifactCompanion(artifact));
      }
    });
  }

  void _validateModelIdentity(ModelRecord model) {
    if (model.id.trim().isEmpty) {
      throw const FormatException('Model id is required');
    }
    if (model.externalModelId.trim().isEmpty) {
      throw const FormatException('Model external id is required');
    }
  }

  Future<void> _validateVariant(ModelRecord model) async {
    if (model.isVariant) {
      final parent = await modelRecordById(model.parentModelId!);
      if (parent == null || parent.parentModelId != null) {
        throw const FormatException('A variant must reference a base model');
      }
      if (parent.isSystemLocked) {
        throw const FormatException('System-locked models cannot have variants');
      }
      if (parent.providerId != model.providerId) {
        throw const FormatException(
          'A variant must reference a base model from the same provider',
        );
      }
      validateModelSuffix(model.suffix!);
      final siblings = await childModelsOf(parent.id);
      if (siblings.any(
        (item) => item.suffix == model.suffix && item.id != model.id,
      )) {
        throw const FormatException(
          'Variant suffix already exists for this model',
        );
      }
    } else if (model.suffix != null || model.parentModelId != null) {
      throw const FormatException('Base models cannot have a parent or suffix');
    }
  }

  ModelsCompanion _modelCompanion(ModelRecord model) {
    return ModelsCompanion.insert(
      id: model.id,
      providerId: model.providerId,
      externalModelId: model.externalModelId,
      displayName: model.displayName,
      parentModelId: Value(model.parentModelId),
      suffix: Value(model.suffix),
      publisher: Value(model.publisher),
      metadataJson: Value(jsonEncode(model.metadata)),
      taskJson: Value(
        jsonEncode([
          for (final declaration in normaliseTaskDeclarations(model.tasks))
            taskDeclarationToJson(declaration),
        ]),
      ),
      isSystemLocked: Value(model.isSystemLocked),
      createdAt: model.createdAt,
      updatedAt: model.updatedAt,
    );
  }

  Future<void> saveModelArtifact(ModelArtifactRecord artifact) async {
    await into(modelArtifacts)
        .insertOnConflictUpdate(_artifactCompanion(artifact));
  }

  ModelArtifactsCompanion _artifactCompanion(ModelArtifactRecord artifact) {
    return ModelArtifactsCompanion.insert(
      id: artifact.id,
      modelId: artifact.modelId,
      externalPath: artifact.externalPath,
      kind: Value(artifact.kind),
      sourceType: Value(artifact.sourceType),
      targetPath: Value(artifact.targetPath),
      format: Value(artifact.format),
      sizeBytes: Value(artifact.sizeBytes),
      enabled: Value(artifact.enabled),
      position: Value(artifact.position),
      createdAt: artifact.createdAt,
      updatedAt: artifact.updatedAt,
    );
  }

  Future<void> saveModelInferenceSettings(ModelSettingsRecord settings) async {
    await into(modelSettings).insertOnConflictUpdate(
      ModelSettingsCompanion.insert(
        id: settings.id,
        modelId: settings.modelId,
        version: Value(settings.version),
        optionsJson: Value(jsonEncode(settings.options.toJson())),
        overridesJson: Value(jsonEncode(settings.overrides)),
        maxThinkingTokens: Value(settings.maxThinkingTokens),
        thinkingConfigJson: Value(jsonEncode(settings.thinkingConfig)),
        updatedAt: settings.updatedAt,
      ),
    );
  }

  /// Row-per-preference store so new actions need no schema change.
  Future<String?> actionPreference(String actionKey) async {
    final row = await (select(
      actionPreferences,
    )..where((row) => row.actionKey.equals(actionKey))).getSingleOrNull();
    return row?.value;
  }

  Future<void> setActionPreference(String actionKey, String value) async {
    await into(actionPreferences).insertOnConflictUpdate(
      ActionPreferencesCompanion.insert(
        actionKey: actionKey,
        value: value,
        updatedAt: DateTime.now(),
      ),
    );
  }

  Future<bool> onboardingCompleted() async {
    return await actionPreference('app.onboardingCompleted') == 'true';
  }

  Future<void> setOnboardingCompleted(bool completed) async {
    await setActionPreference('app.onboardingCompleted', completed.toString());
  }

  Future<bool> toolEmbeddingTipShown() async {
    return await actionPreference('app.toolEmbeddingTipShown') == 'true';
  }

  Future<void> setToolEmbeddingTipShown(bool shown) async {
    await setActionPreference('app.toolEmbeddingTipShown', shown.toString());
  }

  Future<bool> useEmbeddingBeforeRegex() async {
    final raw = await actionPreference('app.useEmbeddingBeforeRegex');
    return raw == 'true';
  }

  Future<void> setUseEmbeddingBeforeRegex(bool enabled) async {
    await setActionPreference('app.useEmbeddingBeforeRegex', enabled.toString());
  }

  Future<List<String>> recentlyUsedToolIds() async {
    final raw = await actionPreference('app.recentlyUsedTools');
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) {
        return [
          for (final item in decoded)
            if (item is String && item.trim().isNotEmpty) item.trim(),
        ];
      }
    } on FormatException {
      // Ignore malformed stored preferences.
    }
    return const [];
  }

  Future<void> recordToolUsage(String toolId) async {
    final id = toolId.trim();
    if (id.isEmpty) return;
    final current = await recentlyUsedToolIds();
    final updated = [
      id,
      for (final existing in current)
        if (existing != id) existing,
    ].take(60).toList();
    await setActionPreference('app.recentlyUsedTools', jsonEncode(updated));
  }

  ModelRecord _mapModelRecord(Model row) {
    final rawTasks = _decodeList(row.taskJson);
    return ModelRecord(
      id: row.id,
      providerId: row.providerId,
      externalModelId: row.externalModelId,
      displayName: row.displayName,
      parentModelId: row.parentModelId,
      suffix: row.suffix,
      publisher: row.publisher,
      metadata: _decodeMap(row.metadataJson),
      tasks: _decodeTaskDeclarations(rawTasks),
      isSystemLocked: row.isSystemLocked,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
    );
  }

  ModelArtifactRecord _mapModelArtifact(ModelArtifact row) =>
      ModelArtifactRecord(
        id: row.id,
        modelId: row.modelId,
        externalPath: row.externalPath,
        kind: row.kind,
        sourceType: row.sourceType,
        targetPath: row.targetPath,
        format: row.format,
        sizeBytes: row.sizeBytes,
        enabled: row.enabled,
        position: row.position,
        createdAt: row.createdAt,
        updatedAt: row.updatedAt,
      );

  ModelSettingsRecord _mapModelSettings(ModelSetting row) =>
      ModelSettingsRecord(
        id: row.id,
        modelId: row.modelId,
        version: row.version,
        options: AiGenerationOptions.fromJson(_decodeMap(row.optionsJson)),
        overrides: _decodeMap(row.overridesJson),
        maxThinkingTokens: row.maxThinkingTokens,
        thinkingConfig: _decodeMap(row.thinkingConfigJson),
        updatedAt: row.updatedAt,
      );

  TaskDeclaration? _decodeTaskDeclaration(Map<String, dynamic> json) {
    return taskDeclarationFromJson(json);
  }

  List<TaskDeclaration> _decodeTaskDeclarations(List<dynamic> raw) {
    final declarations = <TaskDeclaration>[];
    for (final item in raw) {
      if (item is! Map<String, dynamic>) continue;
      final declaration = _decodeTaskDeclaration(item);
      if (declaration != null) declarations.add(declaration);
    }
    return declarations;
  }

  Map<String, dynamic> _decodeMap(String raw) {
    try {
      final value = jsonDecode(raw);
      return value is Map
          ? {for (final entry in value.entries) '${entry.key}': entry.value}
          : <String, dynamic>{};
    } on Object {
      return <String, dynamic>{};
    }
  }

  List<dynamic> _decodeList(String raw) {
    try {
      final value = jsonDecode(raw);
      return value is List ? value : const [];
    } on Object {
      return const [];
    }
  }

  ChatMessage _mapMessage(ChatEntry row) {
    return ChatMessage(
      id: row.id,
      role: row.role == ChatRole.user.name ? ChatRole.user : ChatRole.assistant,
      text: row.content,
      createdAt: row.createdAt,
      attachments: _decodeAttachments(row.attachmentsJson),
      segments: _decodeSegments(row.segmentsJson),
    );
  }

  ChatSession _mapSession(SessionRow row) {
    return ChatSession(
      id: row.id,
      title: row.title,
      createdAt: row.createdAt,
      updatedAt: row.updatedAt,
      pinned: row.pinned,
      archived: row.archived,
    );
  }

  String _encodeAttachments(List<ChatAttachment> attachments) {
    if (attachments.isEmpty) return '[]';
    return jsonEncode([for (final item in attachments) item.toJson()]);
  }

  List<ChatAttachment> _decodeAttachments(String raw) {
    if (raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map<String, dynamic>) ChatAttachment.fromJson(item),
      ];
    } on FormatException {
      return const [];
    }
  }

  String _encodeSegments(List<ChatSegment> segments) {
    if (segments.isEmpty) return '[]';
    return jsonEncode([for (final item in segments) item.toJson()]);
  }

  List<ChatSegment> _decodeSegments(String raw) {
    if (raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return [
        for (final item in decoded)
          if (item is Map)
            ChatSegment.fromJson({
              for (final e in item.entries) '${e.key}': e.value,
            }),
      ];
    } on FormatException {
      return const [];
    }
  }
}
