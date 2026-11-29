import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../../core/providers.dart';
import '../../../data/app_database.dart';
import '../../models/model_record_store.dart';
import '../intelligence_engine.dart';
import '../tools/catalog/builtin_tools.dart';
import '../tools/tool_embedding_service.dart';
import '../tools/tool_execution_pipeline.dart';
import '../tools/tool_registry.dart';
import '../tools/tool_seed_catalog.dart';
import '../tools/tool_vector_store.dart';
import './local/litertlm_provider.dart';
import './provider_registry.dart';
import './remote/anthropic_provider.dart';
import './remote/google_gemini_provider.dart';
import './remote/mistral_provider.dart';
import './remote/oai_spec_provider.dart';
import './remote/openrouter_provider.dart';
import './remote/xai_provider.dart';

const _providerDisplayNames = {
  'local-litertlm': 'Local LiteRT-LM',
  'google-gemini': 'Google Gemini',
  'anthropic': 'Anthropic',
  'xai': 'xAI',
  'mistral': 'Mistral',
  'openai': 'OpenAI',
  'openrouter': 'OpenRouter',
};

String providerDisplayName(String alias) =>
    _providerDisplayNames[alias] ?? alias;

/// Transport factory for remote adapters. Tests inject mocked HTTP clients.
final inferenceHttpClientFactoryProvider = Provider<http.Client Function()>(
  (ref) => http.Client.new,
);

/// Documents directory path, resolved once per session.
final documentsPathProvider = Provider<Future<String>>((ref) async {
  final directory = await getApplicationDocumentsDirectory();
  return directory.path;
});

/// Registry of known provider implementations keyed by logical alias.
final providerRegistryProvider = Provider<ProviderRegistry>((ref) {
  final repository = ref.watch(modelRepositoryProvider);
  final clientFactory = ref.watch(inferenceHttpClientFactoryProvider);
  return ProviderRegistry(
    factories: {
      'local-litertlm': (config) => LiteRtLmLocalProvider(
        config: config,
        createEngine: (path) => NativeLiteRtLmEngine(modelPath: path),
        localModels: () async => repository.modelsForProvider(config.id),
      ),
      'google-gemini': (config) =>
          GoogleGeminiProvider(config: config, clientFactory: clientFactory),
      'anthropic': (config) =>
          AnthropicProvider(config: config, clientFactory: clientFactory),
      'xai': (config) =>
          XaiProvider(config: config, clientFactory: clientFactory),
      'mistral': (config) =>
          MistralProvider(config: config, clientFactory: clientFactory),
      'openai': (config) =>
          OaiSpecProvider(config: config, clientFactory: clientFactory),
      'openrouter': (config) =>
          OpenRouterProvider(config: config, clientFactory: clientFactory),
    },
    fallback: (config) {
      // Custom providers follow the OpenAI-compatible schema by default.
      return OaiSpecProvider(config: config, clientFactory: clientFactory);
    },
  );
});

// Central tool registry populated with built-in tools and synced Drift tools.
final toolRegistryProvider = Provider<ToolRegistry>((ref) {
  final registry = ToolRegistry();
  registerBuiltInTools(registry);
  return registry;
});

final toolVectorStoreProvider = Provider<ToolVectorStore>((ref) {
  final db = ref.watch(databaseProvider);
  return ToolVectorStore(db);
});

final toolEmbeddingServiceProvider = Provider<ToolEmbeddingService>((ref) {
  final db = ref.watch(databaseProvider);
  final vectorStore = ref.watch(toolVectorStoreProvider);
  final embedder = EmbeddingGemmaTextEmbedder(
    resolveModelPath: () async {
      final docs = await ref.read(documentsPathProvider);
      return resolveEmbeddingGemmaPaths(docs).modelPath;
    },
    resolveTokenizerPath: () async {
      final docs = await ref.read(documentsPathProvider);
      return resolveEmbeddingGemmaPaths(docs).tokenizerPath;
    },
  );
  return ToolEmbeddingService(
    db: db,
    vectorStore: vectorStore,
    embedder: embedder,
  );
});

// Seeds built-in tools into Drift, syncs all tools into [toolRegistryProvider],
// and triggers background re-indexing for any missing or stale embeddings.
final toolsSyncProvider = FutureProvider<void>((ref) async {
  final db = ref.watch(databaseProvider);
  final registry = ref.watch(toolRegistryProvider);
  await seedBuiltInToolsIfNeeded(db, registry);
  final rows = await db.allTools();
  registry.syncFromToolRows(rows);
  unawaited(ref.read(toolEmbeddingServiceProvider).syncStaleOrMissingTools());
});

// Tracks whether the first-time tool-embedding tip banner is currently visible.
final toolEmbeddingTipVisibleProvider =
    NotifierProvider<ToolEmbeddingTipController, bool>(
      ToolEmbeddingTipController.new,
    );

class ToolEmbeddingTipController extends Notifier<bool> {
  @override
  bool build() => false;

  Future<void> notifyToolInvoked() async {
    if (state) return;
    final db = ref.read(databaseProvider);
    if (await db.toolEmbeddingTipShown()) return;
    final hasEmbeddingModel = await ref
        .read(toolEmbeddingServiceProvider)
        .isEmbeddingModelAvailable();
    if (hasEmbeddingModel) return;
    await db.setToolEmbeddingTipShown(true);
    state = true;
  }

  Future<void> dismiss() async {
    state = false;
    await ref.read(databaseProvider).setToolEmbeddingTipShown(true);
  }
}

// Active two-path tool execution pipeline wired into IntelligenceEngine.
final toolExecutionPipelineProvider = Provider<ToolExecutionPipeline>((ref) {
  final db = ref.watch(databaseProvider);
  final registry = ref.watch(toolRegistryProvider);
  final embeddingService = ref.watch(toolEmbeddingServiceProvider);
  return ToolExecutionPipeline(
    registry: registry,
    embeddingService: embeddingService,
    resolveUseEmbeddingBeforeRegex: db.useEmbeddingBeforeRegex,
    onToolInvoked: () =>
        ref.read(toolEmbeddingTipVisibleProvider.notifier).notifyToolInvoked(),
    onToolUsed: (toolId) async {
      await db.recordToolUsage(toolId);
      ref.invalidate(recentlyUsedToolIdsProvider);
    },
  );
});

final recentlyUsedToolIdsProvider = FutureProvider<List<String>>((ref) async {
  return ref.watch(databaseProvider).recentlyUsedToolIds();
});

final allToolRowsProvider = FutureProvider<List<ToolRow>>((ref) async {
  final db = ref.watch(databaseProvider);
  final registry = ref.watch(toolRegistryProvider);
  await seedBuiltInToolsIfNeeded(db, registry);
  return db.allTools();
});

final abstractToolsProvider = Provider<List<ToolRow>>((ref) {
  final rows = ref.watch(allToolRowsProvider).value ?? const <ToolRow>[];
  return [
    for (final row in rows)
      if (row.enabled && row.isAbstract && !row.isInternal) row,
  ];
});

/// Intelligence layer that resolves models by internal UUID and delegates to
/// the provider implementation registered for the model's provider.
final intelligenceEngineProvider = Provider<IntelligenceEngine>((ref) {
  final repository = ref.watch(modelRepositoryProvider);
  final registry = ref.watch(providerRegistryProvider);
  final documentsPath = ref.watch(documentsPathProvider);
  final pipeline = ref.watch(toolExecutionPipelineProvider);
  return IntelligenceEngine(
    modelRepository: repository,
    registry: registry,
    documentsPath: documentsPath,
    toolPipeline: pipeline,
  );
});

final intelligenceStatusProvider = Provider<IntelligenceStatus>((ref) {
  final engine = ref.watch(intelligenceEngineProvider);
  return engine.status;
});
