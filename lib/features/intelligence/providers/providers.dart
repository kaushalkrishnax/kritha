import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';

import '../../../core/providers.dart';
import '../../../data/app_database.dart';
import '../../models/model_record_store.dart';
import '../intelligence_engine.dart';
import '../models/model_capabilities.dart';
import '../models/tool_models.dart';
import '../tools/catalog/builtin_tools.dart';
import '../tools/function_gemma_router.dart';
import '../tools/tool_execution_pipeline.dart';
import '../tools/tool_registry.dart';
import './local/litertlm_provider.dart';
import './provider.dart';
import './provider_registry.dart';
import './remote/anthropic_provider.dart';
import './remote/google_gemini_provider.dart';
import './remote/mistral_provider.dart';
import './remote/oai_spec_provider.dart';
import './remote/xai_provider.dart';

const _providerDisplayNames = {
  'local-litertlm': 'Local LiteRT-LM',
  'google-gemini': 'Google Gemini',
  'anthropic': 'Anthropic',
  'xai': 'xAI',
  'mistral': 'Mistral',
  'openai': 'OpenAI',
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
    },
    fallback: (config) {
      // Custom providers follow the OpenAI-compatible schema by default.
      return OaiSpecProvider(config: config, clientFactory: clientFactory);
    },
  );
});

// Central tool registry populated with built-in tools and synced custom Drift tools.
final toolRegistryProvider = Provider<ToolRegistry>((ref) {
  final registry = ToolRegistry();
  registerBuiltInTools(registry);
  return registry;
});

// Syncs user-defined custom tools from Drift into [toolRegistryProvider].
final customToolsSyncProvider = FutureProvider<void>((ref) async {
  final db = ref.watch(databaseProvider);
  final registry = ref.watch(toolRegistryProvider);
  final rows = await db.allCustomTools();
  registry.mergeCustomTools([
    for (final row in rows)
      if (row.enabled)
        RegisteredTool(
          definition: ToolDefinition(
            name: row.name,
            description: row.description,
            parameters: _decodeToolParams(row.parametersJson),
          ),
          tier: ToolTier.custom,
          execute: (call) => {
            'status': 'ok',
            'custom_tool': row.name,
            'action': row.endpointOrAction,
            'arguments': call.arguments,
          },
        ),
  ]);
});

Map<String, dynamic> _decodeToolParams(String raw) {
  try {
    final decoded = jsonDecode(raw);
    if (decoded is Map) {
      return {for (final e in decoded.entries) '${e.key}': e.value};
    }
  } on Object {
    // Fallback to empty object schema.
  }
  return const {'type': 'object', 'properties': <String, dynamic>{}};
}

// Layer 2 FunctionGemma 270M router backed by LiteRtLmLocalProvider.
final localToolRouterProvider = Provider<LocalToolRouter>((ref) {
  final registry = ref.watch(toolRegistryProvider);
  final repository = ref.watch(modelRepositoryProvider);
  final providerRegistry = ref.watch(providerRegistryProvider);

  return LiteRtLmFunctionGemmaRouter(
    registry: registry,
    resolveProviderModel: () async {
      final localModels = await repository.modelsForProvider(
        localLitertlmProviderId,
      );
      for (final record in localModels) {
        if (record.externalModelId == functionGemmaRouterModelId ||
            record.displayName.toLowerCase().contains('functiongemma')) {
          final config = await repository.providerConfigFor(
            localLitertlmProviderId,
          );
          if (config == null) return null;
          final artifacts = await repository.artifactsFor(record.id);
          String? weightsPath;
          for (final a in artifacts) {
            final path = a.record.targetPath;
            if (path != null && path.trim().isNotEmpty) {
              weightsPath = path;
              break;
            }
          }
          if (weightsPath == null) return null;
          final provider = providerRegistry.createProvider(config);
          final model = ProviderModel(
            id: record.id,
            providerId: record.providerId,
            externalModelId: record.externalModelId,
            displayName: record.displayName,
            capabilities: const {InferenceCapability.textGeneration},
            tasks: record.tasks,
            modelPath: weightsPath,
            artifacts: artifacts,
            metadata: record.metadata,
          );
          return (provider: provider, model: model);
        }
      }
      return null;
    },
  );
});

// Active three-layer tool execution pipeline wired into IntelligenceEngine.
final toolExecutionPipelineProvider = Provider<ToolExecutionPipeline>((ref) {
  final registry = ref.watch(toolRegistryProvider);
  final router = ref.watch(localToolRouterProvider);
  return ToolExecutionPipeline(
    registry: registry,
    localRouter: router,
    localRouterEnabled: true,
  );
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
