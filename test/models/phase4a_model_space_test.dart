import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kritha/data/app_database.dart';
import 'package:kritha/features/intelligence/models/task_registry.dart';
import 'package:kritha/models/model_record.dart';

void main() {
  late AppDatabase db;

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    await db.seedDefaultProviders();
  });

  tearDown(() async {
    await db.close();
  });

  test('system-locked FunctionGemma model cannot be deleted or forked', () async {
    final now = DateTime.now();
    await db.saveModelRecord(
      ModelRecord(
        id: lockedFunctionGemmaModelId,
        providerId: localLitertlmProviderId,
        externalModelId: 'kaushalkrishnax/kritha-functiongemma-270m-finetuned',
        displayName: 'FunctionGemma 270M',
        isSystemLocked: true,
        tasks: const [
          TaskDeclaration(
            task: AiTaskId.textGeneration,
            confidence: TaskMetadataConfidence.explicit,
            source: TaskMetadataSource.manual,
          ),
        ],
        createdAt: now,
        updatedAt: now,
      ),
    );

    await expectLater(
      () => db.deleteModelRecord(lockedFunctionGemmaModelId),
      throwsStateError,
    );

    await expectLater(
      () => db.saveModelRecord(
        ModelRecord(
          id: 'variant-1',
          providerId: localLitertlmProviderId,
          externalModelId: 'kaushalkrishnax/kritha-functiongemma-270m-finetuned',
          displayName: 'FunctionGemma-custom',
          parentModelId: lockedFunctionGemmaModelId,
          suffix: 'custom',
          createdAt: now,
          updatedAt: now,
        ),
      ),
      throwsFormatException,
    );
  });

  test('variant artifact overrides do not mutate base default artifacts', () async {
    final now = DateTime.now();
    await db.saveModelWithArtifacts(
      ModelRecord(
        id: 'base-local-1',
        providerId: localLitertlmProviderId,
        externalModelId: 'gemma-3-1b',
        displayName: 'Gemma 3 1B',
        createdAt: now,
        updatedAt: now,
      ),
      [
        ModelArtifactRecord(
          id: 'art-1',
          modelId: 'base-local-1',
          externalPath: 'model.litertlm',
          targetPath: 'models/gemma-3-1b/default/model.litertlm',
          enabled: true,
          createdAt: now,
          updatedAt: now,
        ),
      ],
    );

    final variant = ModelRecord(
      id: 'var-local-1',
      providerId: localLitertlmProviderId,
      externalModelId: 'gemma-3-1b',
      displayName: 'Gemma 3 1B-fast',
      parentModelId: 'base-local-1',
      suffix: 'fast',
      createdAt: now,
      updatedAt: now,
    );
    expect(variant.routingDisplayId, 'gemma-3-1b-fast');
    await db.saveModelRecord(variant);
    await db.setVariantArtifactOverride('var-local-1', 'art-1', false);

    final baseArtifacts = await db.artifactsForModel('base-local-1');
    final variantArtifacts = await db.artifactsForModel('var-local-1');

    expect(baseArtifacts.single.record.enabled, isTrue);
    expect(variantArtifacts.single.inherited, isTrue);
    expect(variantArtifacts.single.record.enabled, isFalse);
  });

  test('onboardingCompleted preference persists across reads', () async {
    expect(await db.onboardingCompleted(), isFalse);
    await db.setOnboardingCompleted(true);
    expect(await db.onboardingCompleted(), isTrue);
  });
}
