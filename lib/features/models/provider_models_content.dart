import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:uuid/uuid.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../data/app_database.dart';
import '../../models/model_record.dart';
import '../../widgets/create_popup.dart';
import '../../widgets/skeleton.dart';
import '../intelligence/models/ai_request.dart';
import '../intelligence/models/task_registry.dart';
import '../intelligence/providers/providers.dart';
import '../providers/providers_controller.dart';
import 'active/active_models.dart';
import 'catalogue/catalogue_providers.dart';
import 'domain/model_tags.dart';
import 'model_record_store.dart';
import 'selection/model_display.dart';
import 'setup/model_artifact_storage.dart';
import 'setup/model_setup_wizard.dart';
import 'widgets/task_tag_editor.dart';
import 'widgets/workspace_header.dart';

class ProviderModelsContent extends ConsumerStatefulWidget {
  const ProviderModelsContent({super.key});

  @override
  ConsumerState<ProviderModelsContent> createState() =>
      _ProviderModelsContentState();
}

class _ProviderModelsContentState extends ConsumerState<ProviderModelsContent> {
  final _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _clearSearch() {
    _searchController.clear();
    setState(() => _query = '');
  }

  @override
  Widget build(BuildContext context) {
    final providers = ref.watch(providersControllerProvider);

    return Column(
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(
            KrithaSpacing.s16,
            KrithaSpacing.s4,
            KrithaSpacing.s16,
            KrithaSpacing.s12,
          ),
          child: _ProviderSearchField(
            controller: _searchController,
            onChanged: (value) => setState(() => _query = value),
            onClear: _clearSearch,
          ),
        ),
        Expanded(
          child: providers.when(
            data: (state) => _ProviderModelsBody(state: state, query: _query),
            loading: () => const _ProviderModelsSkeleton(),
            error: (error, stackTrace) => Padding(
              padding: EdgeInsets.all(KrithaSpacing.s16),
              child: _ProviderModelsError(
                message:
                    'Provider settings could not be loaded from local storage.',
                onRetry: () => ref.invalidate(providersControllerProvider),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ProviderSearchField extends StatelessWidget {
  const _ProviderSearchField({
    required this.controller,
    required this.onChanged,
    required this.onClear,
  });

  final TextEditingController controller;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 50,
      decoration: BoxDecoration(
        color: KrithaColors.bgSurface,
        borderRadius: BorderRadius.circular(KrithaRadius.base),
        border: Border.all(color: KrithaColors.borderSubtle),
      ),
      child: Row(
        children: [
          SizedBox(width: KrithaSpacing.s14),
          KrithaIcon(
            icon: HugeIcons.strokeRoundedSearch01,
            size: KrithaIcons.base,
            color: KrithaColors.textMuted,
          ),
          SizedBox(width: KrithaSpacing.s10),
          Expanded(
            child: TextField(
              key: const ValueKey('provider-models-search'),
              controller: controller,
              onChanged: onChanged,
              textInputAction: TextInputAction.search,
              decoration: const InputDecoration(
                hintText: 'Search provider models',
              ),
            ),
          ),
          if (controller.text.isNotEmpty)
            IconButton(
              tooltip: 'Clear search',
              onPressed: onClear,
              icon: KrithaIcon(
                icon: HugeIcons.strokeRoundedX,
                size: KrithaIcons.sm,
                color: KrithaColors.textMuted,
              ),
            ),
          SizedBox(width: KrithaSpacing.s4),
        ],
      ),
    );
  }
}

class _ProviderModelsBody extends ConsumerWidget {
  const _ProviderModelsBody({required this.state, required this.query});

  final ProvidersState state;
  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeModelsProvider).value;
    final totalModels = active?.models.length ?? 0;

    if (totalModels == 0) {
      return Padding(
        padding: EdgeInsets.all(KrithaSpacing.s16),
        child: WorkspaceCard(
          child: Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: KrithaSpacing.s24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'No provider models available.',
                    style: TextStyle(
                      fontSize: KrithaText.sizeSm,
                      color: KrithaColors.textMuted,
                    ),
                  ),
                  SizedBox(height: KrithaSpacing.s12),
                  OutlinedButton(
                    onPressed: () =>
                        ref.read(activeModelsProvider.notifier).refresh(),
                    child: const Text('Refresh'),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    final remoteProviders = [
      for (final configuration in state.configurations)
        if (configuration.id != localLitertlmProviderId &&
            configuration.hasCredential)
          configuration,
    ];

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        KrithaSpacing.s16,
        KrithaSpacing.s4,
        KrithaSpacing.s16,
        KrithaSpacing.s32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LocalProviderModelGroup(query: query),
          for (final configuration in remoteProviders) ...[
            _ProviderModelGroup(configuration: configuration, query: query),
          ],
        ],
      ),
    );
  }
}

class _LocalProviderModelGroup extends ConsumerWidget {
  const _LocalProviderModelGroup({required this.query});

  final String query;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final active = ref.watch(activeModelsProvider);

    return active.maybeWhen(
      data: (state) {
        final normalized = query.trim().toLowerCase();
        final entries = [
          for (final model in state.models.values)
            if (model.providerId == localLitertlmProviderId && model.isBaseModel)
              (
                model: model,
                tags: state.tags[model.id],
                files: state.artifactFiles[model.id] ??
                    const <ResolvedModelArtifactFile>[],
                variants: [
                  for (final v in state.models.values)
                    if (v.parentModelId == model.id) v,
                ]..sort((a, b) => a.displayName.compareTo(b.displayName)),
              ),
        ]..sort(
            (left, right) => left.model.displayName
                .toLowerCase()
                .compareTo(right.model.displayName.toLowerCase()),
          );
        final filtered = normalized.isEmpty
            ? entries
            : [
                for (final entry in entries)
                  if (entry.model.displayName.toLowerCase().contains(
                        normalized,
                      ) ||
                      entry.model.externalModelId.toLowerCase().contains(
                        normalized,
                      ))
                    entry,
              ];
        if (filtered.isEmpty) return const SizedBox.shrink();

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            WorkspaceSectionTitle('Local Provider'),
            WorkspaceCard(
              child: Column(
                children: [
                  for (var index = 0; index < filtered.length; index++) ...[
                    _ExpandableBaseModelCard(
                      model: filtered[index].model,
                      variants: filtered[index].variants,
                      isLocal: true,
                      tags: filtered[index].tags,
                      files: filtered[index].files,
                    ),
                    if (index != filtered.length - 1)
                      Divider(height: 1, color: KrithaColors.borderFaint),
                  ],
                ],
              ),
            ),
            SizedBox(height: KrithaSpacing.s16),
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _LocalStatusChip extends StatelessWidget {
  const _LocalStatusChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: KrithaSpacing.s8,
        vertical: KrithaSpacing.s4,
      ),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(KrithaRadius.full),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: KrithaText.size2xs,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

class _ProviderModelGroup extends ConsumerStatefulWidget {
  const _ProviderModelGroup({required this.configuration, required this.query});

  final ProviderConfiguration configuration;
  final String query;

  @override
  ConsumerState<_ProviderModelGroup> createState() =>
      _ProviderModelGroupState();
}

class _ProviderModelGroupState extends ConsumerState<_ProviderModelGroup> {
  bool _refreshing = false;

  String get _providerName => providerDisplayName(widget.configuration.alias);

  Future<void> _refreshModels() async {
    if (_refreshing) return;
    setState(() => _refreshing = true);
    try {
      final inserted = await ref
          .read(activeModelsProvider.notifier)
          .refreshProviderModels(widget.configuration.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            inserted == 0
                ? '$_providerName is up to date.'
                : 'Added $inserted new model${inserted == 1 ? '' : 's'} from $_providerName.',
          ),
        ),
      );
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not refresh models for $_providerName.'),
        ),
      );
    } finally {
      if (mounted) setState(() => _refreshing = false);
    }
  }

  Future<void> _openAddManualModel() async {
    await createPopup<void>(
      context: context,
      builder: (_) => _AddManualRemoteModelDialog(
        providerId: widget.configuration.id,
        providerName: _providerName,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = ref.watch(activeModelsProvider);
    return active.maybeWhen(
      data: (activeState) {
        final normalized = widget.query.trim().toLowerCase();
        final entries = [
          for (final model in activeState.models.values)
            if (model.providerId == widget.configuration.id && model.isBaseModel)
              model,
        ]..sort(
            (left, right) => left.displayName
                .toLowerCase()
                .compareTo(right.displayName.toLowerCase()),
          );
        final filtered = normalized.isEmpty
            ? entries
            : [
                for (final model in entries)
                  if (model.displayName.toLowerCase().contains(normalized) ||
                      model.externalModelId.toLowerCase().contains(normalized))
                    model,
              ];

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: WorkspaceSectionTitle(_providerName)),
                TextButton.icon(
                  key: ValueKey('refresh-models-${widget.configuration.id}'),
                  onPressed: _refreshing ? null : _refreshModels,
                  icon: KrithaIcon(
                    icon: HugeIcons.strokeRoundedRotateCcw,
                    size: 14,
                    color: KrithaColors.textSecondary,
                  ),
                  label: Text(_refreshing ? 'Refreshing...' : 'Refresh'),
                ),
                TextButton.icon(
                  key: ValueKey('add-model-${widget.configuration.id}'),
                  onPressed: _openAddManualModel,
                  icon: KrithaIcon(
                    icon: HugeIcons.strokeRoundedPlusSign,
                    size: 14,
                    color: KrithaColors.accentBlue,
                  ),
                  label: const Text('Add Model'),
                ),
              ],
            ),
            if (filtered.isEmpty)
              WorkspaceCard(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: KrithaSpacing.s12),
                  child: Text(
                    'No models registered yet. Use Refresh or Add Model.',
                    style: TextStyle(
                      fontSize: KrithaText.sizeSm,
                      color: KrithaColors.textMuted,
                    ),
                  ),
                ),
              )
            else
              WorkspaceCard(
                child: Column(
                  children: [
                    for (var index = 0; index < filtered.length; index++) ...[
                      _ExpandableBaseModelCard(
                        model: filtered[index],
                        variants: [
                          for (final v in activeState.models.values)
                            if (v.parentModelId == filtered[index].id) v,
                        ]..sort((a, b) => a.displayName.compareTo(b.displayName)),
                        isLocal: false,
                        tags: activeState.tags[filtered[index].id],
                        files: const [],
                      ),
                      if (index != filtered.length - 1)
                        Divider(height: 1, color: KrithaColors.borderFaint),
                    ],
                  ],
                ),
              ),
            SizedBox(height: KrithaSpacing.s16),
          ],
        );
      },
      orElse: () => const SizedBox.shrink(),
    );
  }
}

class _ExpandableBaseModelCard extends ConsumerStatefulWidget {
  const _ExpandableBaseModelCard({
    required this.model,
    required this.variants,
    required this.isLocal,
    required this.tags,
    required this.files,
  });

  final ModelRecord model;
  final List<ModelRecord> variants;
  final bool isLocal;
  final ModelTags? tags;
  final List<ResolvedModelArtifactFile> files;

  @override
  ConsumerState<_ExpandableBaseModelCard> createState() =>
      _ExpandableBaseModelCardState();
}

class _ExpandableBaseModelCardState
    extends ConsumerState<_ExpandableBaseModelCard> {
  bool _expanded = false;
  ModelSettingsRecord? _baseSettings;

  Future<void> _toggleExpanded() async {
    final next = !_expanded;
    setState(() => _expanded = next);
    if (next && _baseSettings == null) {
      final loaded = await ref
          .read(modelRepositoryProvider)
          .settingsFor(widget.model.id);
      if (mounted) {
        setState(() => _baseSettings = loaded);
      }
    }
  }

  Future<void> _openCreateVariant() async {
    await createPopup<void>(
      context: context,
      builder: (_) => _CreateVariantDialog(baseModel: widget.model),
    );
  }

  Future<void> _deleteBaseModel() async {
    try {
      await ref
          .read(activeModelsProvider.notifier)
          .deleteModelRecord(widget.model.id);
    } on Object catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$error')),
      );
    }
  }

  Future<void> _openManageSetup() async {
    final repositoryId =
        widget.model.metadata['repositoryId'] as String? ??
        widget.model.externalModelId;
    try {
      final details = await ref
          .read(modelCatalogueProvider)
          .details(repositoryId);
      if (!mounted) return;
      await showModelSetupWizard(
        context,
        details: details,
        managedModel: widget.model,
      );
      ref.invalidate(activeModelsProvider);
    } on Object {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Could not open model setup. Check the connection and retry.',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final model = widget.model;
    final options = _baseSettings?.options ?? const AiGenerationOptions();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          onTap: _toggleExpanded,
          child: Padding(
            padding: EdgeInsets.symmetric(vertical: KrithaSpacing.s10),
            child: Row(
              children: [
                KrithaIcon(
                  icon: HugeIcons.strokeRoundedCpu,
                  size: KrithaIcons.base,
                  color: KrithaColors.textMuted,
                ),
                SizedBox(width: KrithaSpacing.s10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        displayModelName(model.displayName),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: KrithaText.sizeSm,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      Text(
                        model.externalModelId,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: KrithaText.size2xs,
                          color: KrithaColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
                if (model.isSystemLocked)
                  _LocalStatusChip(
                    label: 'System Locked (Layer 2)',
                    color: KrithaColors.accentBlue,
                  )
                else if (widget.variants.isNotEmpty)
                  _LocalStatusChip(
                    label:
                        '${widget.variants.length} variant${widget.variants.length == 1 ? '' : 's'}',
                    color: KrithaColors.textSecondary,
                  ),
                SizedBox(width: KrithaSpacing.s4),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  size: 18,
                  color: KrithaColors.textMuted,
                ),
              ],
            ),
          ),
        ),
        if (_expanded) ...[
          Padding(
            padding: EdgeInsets.only(
              left: KrithaSpacing.s16,
              bottom: KrithaSpacing.s12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Task Tags (Read-only)',
                  style: TextStyle(
                    fontSize: KrithaText.size2xs,
                    fontWeight: FontWeight.w600,
                    color: KrithaColors.textMuted,
                  ),
                ),
                SizedBox(height: KrithaSpacing.s6),
                Wrap(
                  spacing: KrithaSpacing.s6,
                  runSpacing: KrithaSpacing.s6,
                  children: [
                    if (model.tasks.isEmpty)
                      _LocalStatusChip(
                        label: 'Text Generation',
                        color: KrithaColors.textMuted,
                      )
                    else
                      for (final declaration in model.tasks)
                        _LocalStatusChip(
                          label: declaration.task.displayName,
                          color: KrithaColors.textSecondary,
                        ),
                  ],
                ),
                SizedBox(height: KrithaSpacing.s10),
                Text(
                  'Default Settings (Read-only): '
                  'temp ${options.temperature.toStringAsFixed(2)} · '
                  'topP ${options.topP.toStringAsFixed(2)} · '
                  'topK ${options.topK}'
                  '${options.maxOutputTokens != null ? ' · maxTokens ${options.maxOutputTokens}' : ''}',
                  style: TextStyle(
                    fontSize: KrithaText.sizeXs,
                    color: KrithaColors.textMuted,
                  ),
                ),
                SizedBox(height: KrithaSpacing.s10),
                if (model.isSystemLocked)
                  Text(
                    'Managed from Settings -> Local Assistant Setup. '
                    'Cannot be deleted, renamed, or forked.',
                    style: TextStyle(
                      fontSize: KrithaText.sizeXs,
                      color: KrithaColors.textMuted,
                    ),
                  )
                else
                  Wrap(
                    spacing: KrithaSpacing.s8,
                    runSpacing: KrithaSpacing.s8,
                    children: [
                      OutlinedButton.icon(
                        key: ValueKey('create-variant-${model.id}'),
                        onPressed: _openCreateVariant,
                        icon: KrithaIcon(
                          icon: HugeIcons.strokeRoundedPlusSign,
                          size: 14,
                        ),
                        label: const Text('Create a variant to customize settings'),
                      ),
                      if (widget.isLocal)
                        OutlinedButton(
                          key: ValueKey('manage-setup-${model.id}'),
                          onPressed: _openManageSetup,
                          child: const Text('Manage Artifacts'),
                        ),
                      OutlinedButton(
                        key: ValueKey('delete-model-${model.id}'),
                        onPressed: _deleteBaseModel,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: KrithaColors.error,
                        ),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                if (widget.variants.isNotEmpty) ...[
                  SizedBox(height: KrithaSpacing.s12),
                  for (final variant in widget.variants)
                    _ExpandableVariantCard(
                      baseModel: model,
                      variant: variant,
                      isLocal: widget.isLocal,
                    ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _ExpandableVariantCard extends ConsumerStatefulWidget {
  const _ExpandableVariantCard({
    required this.baseModel,
    required this.variant,
    required this.isLocal,
  });

  final ModelRecord baseModel;
  final ModelRecord variant;
  final bool isLocal;

  @override
  ConsumerState<_ExpandableVariantCard> createState() =>
      _ExpandableVariantCardState();
}

class _ExpandableVariantCardState
    extends ConsumerState<_ExpandableVariantCard> {
  bool _expanded = false;
  bool _loaded = false;
  late TextEditingController _tempController;
  late TextEditingController _topPController;
  late TextEditingController _topKController;
  late TextEditingController _maxTokensController;
  late List<AiTaskId> _selectedTasks;
  List<ResolvedModelArtifact> _artifacts = const [];

  @override
  void initState() {
    super.initState();
    _tempController = TextEditingController(text: '1.0');
    _topPController = TextEditingController(text: '0.95');
    _topKController = TextEditingController(text: '40');
    _maxTokensController = TextEditingController();
    _selectedTasks = [
      for (final t in widget.variant.tasks) t.task,
    ];
  }

  @override
  void dispose() {
    _tempController.dispose();
    _topPController.dispose();
    _topKController.dispose();
    _maxTokensController.dispose();
    super.dispose();
  }

  Future<void> _loadDetails() async {
    if (_loaded) return;
    final repo = ref.read(modelRepositoryProvider);
    final settings = await repo.settingsFor(widget.variant.id);
    final artifacts = widget.isLocal
        ? await repo.artifactsFor(widget.variant.id)
        : const <ResolvedModelArtifact>[];
    if (!mounted) return;
    final opts = settings?.options ?? const AiGenerationOptions();
    _tempController.text = opts.temperature.toString();
    _topPController.text = opts.topP.toString();
    _topKController.text = opts.topK.toString();
    _maxTokensController.text = opts.maxOutputTokens?.toString() ?? '';
    setState(() {
      _artifacts = artifacts;
      _loaded = true;
    });
  }

  Future<void> _saveVariant() async {
    final repo = ref.read(modelRepositoryProvider);
    final existing = await repo.settingsFor(widget.variant.id);
    final opts = AiGenerationOptions(
      temperature:
          double.tryParse(_tempController.text.trim()) ??
          existing?.options.temperature ??
          1.0,
      topP:
          double.tryParse(_topPController.text.trim()) ??
          existing?.options.topP ??
          0.95,
      topK:
          int.tryParse(_topKController.text.trim()) ??
          existing?.options.topK ??
          40,
      maxOutputTokens: int.tryParse(_maxTokensController.text.trim()),
    );

    if (widget.isLocal && _selectedTasks.isNotEmpty) {
      final originalIds = {for (final t in widget.variant.tasks) t.task};
      final currentIds = _selectedTasks.toSet();
      final tagsChanged =
          originalIds.length != currentIds.length ||
          !originalIds.containsAll(currentIds);
      if (tagsChanged) {
        if (!mounted) return;
        final confirmed = await confirmTaskTagSave(context, ref);
        if (!confirmed) return;
        await repo.saveModel(
          widget.variant.copyWith(
            tasks: [
              for (final t in _selectedTasks)
                TaskDeclaration(
                  task: t,
                  confidence: TaskMetadataConfidence.explicit,
                  source: TaskMetadataSource.manual,
                ),
            ],
            updatedAt: DateTime.now(),
          ),
        );
      }
    }

    await repo.saveSettings(
      ModelSettingsRecord(
        id: existing?.id ?? const Uuid().v4(),
        modelId: widget.variant.id,
        options: opts,
        updatedAt: DateTime.now(),
      ),
    );
    ref.invalidate(activeModelsProvider);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved ${widget.variant.routingDisplayId}')),
    );
  }

  Future<void> _toggleInheritedArtifact(
    ResolvedModelArtifact artifact,
    bool enabled,
  ) async {
    await ref
        .read(databaseProvider)
        .setVariantArtifactOverride(
          widget.variant.id,
          artifact.record.id,
          enabled,
        );
    final updated = await ref
        .read(modelRepositoryProvider)
        .artifactsFor(widget.variant.id);
    if (mounted) setState(() => _artifacts = updated);
    ref.invalidate(activeModelsProvider);
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: EdgeInsets.only(top: KrithaSpacing.s8),
      padding: EdgeInsets.all(KrithaSpacing.s10),
      decoration: BoxDecoration(
        color: KrithaColors.bgTertiary,
        borderRadius: BorderRadius.circular(KrithaRadius.sm),
        border: Border.all(color: KrithaColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: () {
              final next = !_expanded;
              setState(() => _expanded = next);
              if (next) _loadDetails();
            },
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    widget.variant.routingDisplayId,
                    style: TextStyle(
                      fontSize: KrithaText.sizeSm,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Delete variant',
                  onPressed: () => ref
                      .read(activeModelsProvider.notifier)
                      .deleteModelRecord(widget.variant.id),
                  icon: KrithaIcon(
                    icon: HugeIcons.strokeRoundedTrash,
                    size: 16,
                    color: KrithaColors.error,
                  ),
                ),
                Icon(
                  _expanded
                      ? Icons.keyboard_arrow_up
                      : Icons.keyboard_arrow_down,
                  size: 18,
                  color: KrithaColors.textMuted,
                ),
              ],
            ),
          ),
          if (_expanded) ...[
            SizedBox(height: KrithaSpacing.s8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _tempController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Temperature'),
                  ),
                ),
                SizedBox(width: KrithaSpacing.s8),
                Expanded(
                  child: TextField(
                    controller: _topPController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Top P'),
                  ),
                ),
              ],
            ),
            SizedBox(height: KrithaSpacing.s8),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _topKController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Top K'),
                  ),
                ),
                SizedBox(width: KrithaSpacing.s8),
                Expanded(
                  child: TextField(
                    controller: _maxTokensController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Max Tokens'),
                  ),
                ),
              ],
            ),
            if (widget.isLocal) ...[
              SizedBox(height: KrithaSpacing.s12),
              Text(
                'Local Variant Task Tags',
                style: TextStyle(
                  fontSize: KrithaText.sizeXs,
                  fontWeight: FontWeight.w600,
                ),
              ),
              SizedBox(height: KrithaSpacing.s6),
              TaskTagEditor(
                selectedTasks: _selectedTasks,
                onChanged: (next) => setState(() => _selectedTasks = next),
              ),
              if (_artifacts.isNotEmpty) ...[
                SizedBox(height: KrithaSpacing.s12),
                Text(
                  'Artifacts (Inherited default files are selectable overrides)',
                  style: TextStyle(
                    fontSize: KrithaText.sizeXs,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                for (final artifact in _artifacts)
                  CheckboxListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    value: artifact.record.enabled,
                    onChanged: artifact.inherited
                        ? (val) => _toggleInheritedArtifact(
                            artifact,
                            val ?? true,
                          )
                        : null,
                    title: Text(
                      artifact.record.targetPath ?? artifact.record.externalPath,
                      style: TextStyle(fontSize: KrithaText.sizeXs),
                    ),
                    subtitle: Text(
                      artifact.inherited ? 'Inherited from default' : 'Variant file',
                      style: TextStyle(fontSize: KrithaText.size2xs),
                    ),
                  ),
              ],
            ],
            SizedBox(height: KrithaSpacing.s10),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                if (widget.isLocal) ...[
                  OutlinedButton(
                    key: ValueKey('manage-variant-artifacts-${widget.variant.id}'),
                    onPressed: () async {
                      final repoId =
                          widget.baseModel.metadata['repositoryId']
                              as String? ??
                          widget.baseModel.externalModelId;
                      try {
                        final details = await ref
                            .read(modelCatalogueProvider)
                            .details(repoId);
                        if (!context.mounted) return;
                        await showModelSetupWizard(
                          context,
                          details: details,
                          managedModel: widget.variant,
                        );
                        ref.invalidate(activeModelsProvider);
                      } on Object {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text(
                              'Could not open variant artifacts.',
                            ),
                          ),
                        );
                      }
                    },
                    child: const Text('Manage Artifacts'),
                  ),
                  SizedBox(width: KrithaSpacing.s8),
                ],
                FilledButton(
                  onPressed: widget.isLocal && _selectedTasks.isEmpty
                      ? null
                      : _saveVariant,
                  child: const Text('Save Variant'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _CreateVariantDialog extends ConsumerStatefulWidget {
  const _CreateVariantDialog({required this.baseModel});

  final ModelRecord baseModel;

  @override
  ConsumerState<_CreateVariantDialog> createState() =>
      _CreateVariantDialogState();
}

class _CreateVariantDialogState extends ConsumerState<_CreateVariantDialog> {
  final _suffixController = TextEditingController();
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _suffixController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(activeModelsProvider.notifier)
          .createVariant(
            baseModelId: widget.baseModel.id,
            suffix: _suffixController.text,
          );
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '$error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CreatePopup(
      title: 'Create variant',
      actions: [
        PopupSecondaryButton(
          label: 'Cancel',
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
        PopupPrimaryButton(
          label: _saving ? 'Creating...' : 'Create',
          onPressed: _saving ? null : _submit,
        ),
      ],
      child: Padding(
        padding: EdgeInsets.all(KrithaSpacing.s20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Base model: ${widget.baseModel.externalModelId}',
              style: TextStyle(
                fontSize: KrithaText.sizeXs,
                color: KrithaColors.textMuted,
              ),
            ),
            SizedBox(height: KrithaSpacing.s10),
            TextField(
              controller: _suffixController,
              decoration: InputDecoration(
                labelText: 'Variant suffix',
                prefixText: '${widget.baseModel.externalModelId}-',
                hintText: 'creative',
                errorText: _error,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddManualRemoteModelDialog extends ConsumerStatefulWidget {
  const _AddManualRemoteModelDialog({
    required this.providerId,
    required this.providerName,
  });

  final String providerId;
  final String providerName;

  @override
  ConsumerState<_AddManualRemoteModelDialog> createState() =>
      _AddManualRemoteModelDialogState();
}

class _AddManualRemoteModelDialogState
    extends ConsumerState<_AddManualRemoteModelDialog> {
  final _modelIdController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _tempController = TextEditingController(text: '1.0');
  List<AiTaskId> _selectedTasks = [AiTaskId.textGeneration];
  String? _error;
  bool _saving = false;

  @override
  void dispose() {
    _modelIdController.dispose();
    _displayNameController.dispose();
    _tempController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedTasks.isEmpty) return;
    final confirmed = await confirmTaskTagSave(context, ref);
    if (!confirmed || !mounted) return;
    setState(() {
      _saving = true;
      _error = null;
    });
    try {
      await ref
          .read(activeModelsProvider.notifier)
          .createManualRemoteModel(
            providerId: widget.providerId,
            externalModelId: _modelIdController.text,
            displayName: _displayNameController.text,
            tasks: _selectedTasks,
            options: AiGenerationOptions(
              temperature: double.tryParse(_tempController.text.trim()) ?? 1.0,
            ),
          );
      if (mounted) Navigator.of(context).pop();
    } on Object catch (error) {
      if (mounted) {
        setState(() {
          _saving = false;
          _error = '$error';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return CreatePopup(
      title: 'Add model to ${widget.providerName}',
      actions: [
        PopupSecondaryButton(
          label: 'Cancel',
          onPressed: _saving ? null : () => Navigator.of(context).pop(),
        ),
        PopupPrimaryButton(
          label: _saving ? 'Saving...' : 'Save',
          onPressed: _saving || _selectedTasks.isEmpty ? null : _submit,
        ),
      ],
      child: SingleChildScrollView(
        padding: EdgeInsets.all(KrithaSpacing.s20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _modelIdController,
              decoration: InputDecoration(
                labelText: 'Model ID',
                hintText: '@cf/meta/llama-3.3-70b-instruct-fp8-fast',
                errorText: _error,
              ),
            ),
            SizedBox(height: KrithaSpacing.s10),
            TextField(
              controller: _displayNameController,
              decoration: const InputDecoration(
                labelText: 'Display name (optional)',
              ),
            ),
            SizedBox(height: KrithaSpacing.s10),
            TextField(
              controller: _tempController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Initial temperature',
              ),
            ),
            SizedBox(height: KrithaSpacing.s12),
            Text(
              'Canonical Task Tags',
              style: TextStyle(
                fontSize: KrithaText.sizeXs,
                fontWeight: FontWeight.w600,
              ),
            ),
            SizedBox(height: KrithaSpacing.s6),
            TaskTagEditor(
              selectedTasks: _selectedTasks,
              onChanged: (next) => setState(() => _selectedTasks = next),
            ),
          ],
        ),
      ),
    );
  }
}

class _ProviderModelsError extends StatelessWidget {
  const _ProviderModelsError({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return WorkspaceCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            message,
            style: TextStyle(
              fontSize: KrithaText.sizeSm,
              color: KrithaColors.textMuted,
            ),
          ),
          SizedBox(height: KrithaSpacing.s12),
          OutlinedButton(
            onPressed: onRetry,
            style: OutlinedButton.styleFrom(
              foregroundColor: KrithaColors.textSecondary,
              side: BorderSide(color: KrithaColors.borderStrong),
              minimumSize: const Size(0, 44),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(KrithaRadius.base),
              ),
            ),
            child: const Text('Retry'),
          ),
        ],
      ),
    );
  }
}

class _ProviderModelsSkeleton extends StatelessWidget {
  const _ProviderModelsSkeleton();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        KrithaSpacing.s16,
        KrithaSpacing.s4,
        KrithaSpacing.s16,
        KrithaSpacing.s32,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var index = 0; index < 3; index++) ...[
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SkeletonBox(width: 120, height: 16),
                SizedBox(height: KrithaSpacing.s8),
                WorkspaceCard(child: const _ProviderGroupSkeleton()),
              ],
            ),
            SizedBox(height: KrithaSpacing.s16),
          ],
        ],
      ),
    );
  }
}

class _ProviderGroupSkeleton extends StatelessWidget {
  const _ProviderGroupSkeleton();

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (var index = 0; index < 3; index++) ...[
          Padding(
            padding: EdgeInsets.symmetric(vertical: KrithaSpacing.s10),
            child: Row(
              children: [
                SkeletonBox(
                  width: 36,
                  height: 36,
                  radius: BorderRadius.circular(KrithaRadius.full),
                ),
                SizedBox(width: KrithaSpacing.s10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      SkeletonBox(width: 150, height: 12),
                      SizedBox(height: KrithaSpacing.s6),
                      SkeletonBox(width: 100, height: 10),
                    ],
                  ),
                ),
              ],
            ),
          ),
          if (index != 2) Divider(height: 1, color: KrithaColors.borderFaint),
        ],
      ],
    );
  }
}
