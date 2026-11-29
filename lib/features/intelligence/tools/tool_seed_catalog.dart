import 'dart:convert';

import 'package:drift/drift.dart';

import '../../../data/app_database.dart';
import 'canonical_tool_seed_data.dart';
import 'tool_embedding_service.dart';
import 'tool_registry.dart';

String formatToolDisplayName(String id) {
  final words = id.split('_').where((w) => w.isNotEmpty);
  return words
      .map((w) => '${w[0].toUpperCase()}${w.substring(1)}')
      .join(' ');
}

// Seeds all built-in non-internal tools from [registry] into Drift [db]
// using canonical metadata for the 30 deterministic and 50 abstract tools,
// without overwriting user-edited rows.
Future<void> seedBuiltInToolsIfNeeded(
  AppDatabase db,
  ToolRegistry registry,
) async {
  final existing = await db.allTools();
  final existingIds = {for (final row in existing) row.id};
  final now = DateTime.now();
  final toInsert = <ToolRow>[];

  for (final tool in registry.allTools) {
    if (!tool.isBuiltIn || tool.isInternal) continue;
    final id = tool.definition.name;
    if (existingIds.contains(id)) continue;

    final meta = canonicalToolSeedMeta[id];
    final isAbstract = meta != null
        ? meta.isAbstract
        : tool.tier != ToolTier.deterministic;
    final commands = meta != null
        ? meta.commonCommands.take(10).toList()
        : (isAbstract
              ? const <String>[]
              : [id.replaceAll('_', ' ')]);
    final displayName =
        meta?.displayName ?? tool.displayName ?? formatToolDisplayName(id);
    final regexPattern = meta?.regexPattern ??
        (tool.patterns.isNotEmpty
            ? tool.patterns.map((p) => p.pattern.pattern).join('|')
            : null);

    final row = ToolRow(
      id: id,
      displayName: displayName,
      description: tool.definition.description,
      parametersJson: jsonEncode(tool.definition.parameters),
      commonCommandsJson: jsonEncode(commands),
      isAbstract: isAbstract,
      isBuiltIn: true,
      isInternal: false,
      enabled: tool.enabled,
      regexPattern: regexPattern,
      actionType: 'native',
      actionConfigJson: '{}',
      embeddingContentHash: null,
      priority: meta?.priority ?? 0,
      createdAt: now,
      updatedAt: now,
    );
    final hash = ToolEmbeddingService.computeContentHash(row);
    toInsert.add(row.copyWith(embeddingContentHash: Value(hash)));
  }

  if (toInsert.isNotEmpty) {
    await db.saveToolsBatch(toInsert);
  }
}
