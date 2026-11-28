import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kritha/data/app_database.dart';
import 'package:kritha/features/intelligence/models/task_registry.dart';
import 'package:kritha/features/models/catalogue/catalogue_model.dart';
import 'package:kritha/features/models/catalogue/model_task_derivation.dart';
import 'package:kritha/features/models/setup/model_artifact_storage.dart';
import 'package:kritha/models/model_record.dart';

void main() {
  group('Directory isolation and legacy flat-directory migration', () {
    test('sanitizes repo IDs and isolates default/ vs variant/ paths', () {
      final defaultRoot = FileModelArtifactStorage.rootFor(
        documentsPath: '/tmp/kritha_docs',
        modelId: 'google/gemma-3-1b',
      );
      final variantRoot = FileModelArtifactStorage.rootFor(
        documentsPath: '/tmp/kritha_docs',
        modelId: 'google/gemma-3-1b',
        suffix: 'fast',
      );
      expect(defaultRoot, endsWith('model_artifacts${Platform.pathSeparator}google_gemma-3-1b${Platform.pathSeparator}default'));
      expect(variantRoot, endsWith('model_artifacts${Platform.pathSeparator}google_gemma-3-1b${Platform.pathSeparator}fast'));
    });

    test('migrates legacy flat files into default/ without touching variants', () async {
      final tempDir = await Directory.systemTemp.createTemp('kritha_legacy_');
      addTearDown(() => tempDir.delete(recursive: true));

      final legacyModelDir = Directory('${tempDir.path}/model_artifacts/org_model');
      await legacyModelDir.create(recursive: true);
      await File('${legacyModelDir.path}/weights.litertlm').writeAsString('bin');

      final migrated = await FileModelArtifactStorage.migrateLegacyFlatDirectoryIfNeeded(
        documentsPath: tempDir.path,
        modelId: 'org/model',
      );
      expect(migrated, isTrue);
      expect(
        await File('${legacyModelDir.path}/default/weights.litertlm').exists(),
        isTrue,
      );
      expect(
        await File('${legacyModelDir.path}/weights.litertlm').exists(),
        isFalse,
      );
    });
  });

  group('Variant artifact overrides and base reconciliation', () {
    late AppDatabase db;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      await db.seedDefaultProviders();
    });

    tearDown(() async {
      await db.close();
    });

    test('variant overrides toggle inherited files and reconcile on base deletion', () async {
      final now = DateTime.now();
      await db.saveModelWithArtifacts(
        ModelRecord(
          id: 'base-1',
          providerId: localLitertlmProviderId,
          externalModelId: 'org/base-model',
          displayName: 'Base Model',
          createdAt: now,
          updatedAt: now,
        ),
        [
          ModelArtifactRecord(
            id: 'base-art-1',
            modelId: 'base-1',
            externalPath: 'model.litertlm',
            kind: 'weights',
            targetPath: 'model.litertlm',
            enabled: true,
            createdAt: now,
            updatedAt: now,
          ),
        ],
      );

      await db.saveModelWithArtifacts(
        ModelRecord(
          id: 'var-1',
          providerId: localLitertlmProviderId,
          externalModelId: 'org/base-model',
          displayName: 'Base Model-custom',
          parentModelId: 'base-1',
          suffix: 'custom',
          createdAt: now,
          updatedAt: now,
        ),
        [
          ModelArtifactRecord(
            id: 'var-art-1',
            modelId: 'var-1',
            externalPath: 'lora.bin',
            kind: 'helper',
            targetPath: 'lora.bin',
            enabled: true,
            createdAt: now,
            updatedAt: now,
          ),
        ],
      );

      await db.setVariantArtifactOverride('var-1', 'base-art-1', false);
      expect(await db.countOverridesForBaseArtifact('base-art-1'), 1);

      final resolvedVariant = await db.artifactsForModel('var-1');
      expect(resolvedVariant, hasLength(2));
      expect(resolvedVariant[0].inherited, isTrue);
      expect(resolvedVariant[0].record.enabled, isFalse);
      expect(resolvedVariant[1].inherited, isFalse);
      expect(resolvedVariant[1].record.enabled, isTrue);

      final resolvedBase = await db.artifactsForModel('base-1');
      expect(resolvedBase.single.record.enabled, isTrue);

      await db.deleteOverridesForBaseArtifact('base-art-1');
      expect(await db.countOverridesForBaseArtifact('base-art-1'), 0);
    });
  });

  group('Hugging Face pipeline_tag mapping', () {
    test('maps canonical pipeline tags and preserves unknown tags separately', () {
      const model = CatalogueModel(
        id: 'org/vision-chat',
        pipelineTag: 'image-text-to-text',
        tags: ['text-generation', 'custom-unmapped-tag'],
      );
      final derived = deriveTaskMetadata(model);
      final tasks = derived.declarations.map((d) => d.task).toSet();
      expect(tasks, containsAll([AiTaskId.imageTextToText, AiTaskId.textGeneration]));
      expect(derived.unknownUpstreamValues, contains('custom-unmapped-tag'));
    });
  });
}
