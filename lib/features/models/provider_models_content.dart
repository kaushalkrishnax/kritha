import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:uuid/uuid.dart';

import '../../core/capability_colors.dart';
import '../../core/theme.dart';
import '../../data/app_database.dart';
import '../../models/model_record.dart';
import '../../widgets/create_popup.dart';
import '../../widgets/kritha_form_field.dart';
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
                    _ExpandableModelCard(
                      model: filtered[index].model,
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
                      _ExpandableModelCard(
                        model: filtered[index],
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

class _ExpandableModelCard extends ConsumerStatefulWidget {
  const _ExpandableModelCard({
    required this.model,
    required this.isLocal,
    required this.tags,
    required this.files,
  });

  final ModelRecord model;
  final bool isLocal;
  final ModelTags? tags;
  final List<ResolvedModelArtifactFile> files;

  @override
  ConsumerState<_ExpandableModelCard> createState() =>
      _ExpandableModelCardState();
}

class _ExpandableModelCardState extends ConsumerState<_ExpandableModelCard> {
  bool _expanded = false;
  bool _loaded = false;
  bool _saving = false;
  late TextEditingController _modelIdController;
  late TextEditingController _tempController;
  late TextEditingController _topPController;
  late TextEditingController _topKController;
  late TextEditingController _maxTokensController;
  late TextEditingController _thinkingTokensController;
  late List<AiTaskId> _selectedTasks;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _modelIdController = TextEditingController(
      text: widget.model.externalModelId,
    );
    _tempController = TextEditingController(text: '1.0');
    _topPController = TextEditingController(text: '0.95');
    _topKController = TextEditingController(text: '40');
    _maxTokensController = TextEditingController();
    _thinkingTokensController = TextEditingController();
    _selectedTasks = [
      for (final t in widget.model.tasks) t.task,
    ];
    if (_selectedTasks.isEmpty) {
      _selectedTasks = [AiTaskId.textGeneration];
    }
  }

  @override
  void dispose() {
    _modelIdController.dispose();
    _tempController.dispose();
    _topPController.dispose();
    _topKController.dispose();
    _maxTokensController.dispose();
    _thinkingTokensController.dispose();
    super.dispose();
  }

  Future<void> _toggleExpanded() async {
    final next = !_expanded;
    setState(() => _expanded = next);
    if (next && !_loaded) {
      final loaded = await ref
          .read(modelRepositoryProvider)
          .settingsFor(widget.model.id);
      if (!mounted) return;
      final opts = loaded?.options ?? const AiGenerationOptions();
      _tempController.text = opts.temperature.toString();
      _topPController.text = opts.topP.toString();
      _topKController.text = opts.topK.toString();
      _maxTokensController.text = opts.maxOutputTokens?.toString() ?? '';
      _thinkingTokensController.text =
          loaded?.maxThinkingTokens?.toString() ?? '';
      setState(() => _loaded = true);
    }
  }

  Future<void> _saveModel() async {
    if (widget.model.isSystemLocked) return;
    final nextModelId = _modelIdController.text.trim();
    if (nextModelId.isEmpty) {
      setState(() => _errorText = 'Model ID is required.');
      return;
    }
    if (_selectedTasks.isEmpty) {
      setState(() => _errorText = 'Select at least one canonical task tag.');
      return;
    }

    setState(() {
      _saving = true;
      _errorText = null;
    });

    try {
      final repo = ref.read(modelRepositoryProvider);
      final existing = await repo.settingsFor(widget.model.id);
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
      final maxThinkingTokens = int.tryParse(
        _thinkingTokensController.text.trim(),
      );

      final updatedModel = widget.model.copyWith(
        externalModelId: nextModelId,
        tasks: [
          for (final task in _selectedTasks)
            TaskDeclaration(
              task: task,
              confidence: TaskMetadataConfidence.explicit,
              source: TaskMetadataSource.manual,
            ),
        ],
        updatedAt: DateTime.now(),
      );
      await repo.saveModel(updatedModel);
      await repo.saveSettings(
        ModelSettingsRecord(
          id: existing?.id ?? const Uuid().v4(),
          modelId: widget.model.id,
          options: opts,
          maxThinkingTokens: maxThinkingTokens,
          updatedAt: DateTime.now(),
        ),
      );
      ref.invalidate(activeModelsProvider);
      if (!mounted) return;
      setState(() => _saving = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Saved ${displayModelName(updatedModel.displayName)}')),
      );
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _saving = false;
        _errorText = '$error';
      });
    }
  }

  Future<void> _deleteModel() async {
    if (widget.model.isSystemLocked) return;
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
    final locked = model.isSystemLocked;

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
                if (locked)
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: KrithaSpacing.s8,
                      vertical: KrithaSpacing.s4,
                    ),
                    decoration: BoxDecoration(
                      color: KrithaColors.textMuted.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(KrithaRadius.full),
                      border: Border.all(
                        color: KrithaColors.textMuted.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.lock_outline,
                          size: 12,
                          color: KrithaColors.textMuted,
                        ),
                        SizedBox(width: KrithaSpacing.s4),
                        Text(
                          'System',
                          style: TextStyle(
                            fontSize: KrithaText.size2xs,
                            fontWeight: FontWeight.w600,
                            color: KrithaColors.textMuted,
                          ),
                        ),
                      ],
                    ),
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
        if (_expanded)
          Padding(
            padding: EdgeInsets.only(
              left: KrithaSpacing.s16,
              bottom: KrithaSpacing.s12,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KrithaFormField(
                  label: 'Model ID',
                  controller: _modelIdController,
                  enabled: !locked,
                  trailing: locked
                      ? Icon(
                          Icons.lock_outline,
                          size: 16,
                          color: KrithaColors.textDimmed,
                        )
                      : null,
                ),
                SizedBox(height: KrithaSpacing.s10),
                if (locked)
                  Wrap(
                    spacing: KrithaSpacing.s6,
                    runSpacing: KrithaSpacing.s6,
                    children: [
                      for (final declaration in model.tasks)
                        _LocalStatusChip(
                          label: declaration.task.displayName,
                          color: taskColor(declaration.task),
                        ),
                    ],
                  )
                else ...[
                  Text(
                    'Capabilities',
                    style: TextStyle(
                      fontSize: KrithaText.sizeXs,
                      fontWeight: FontWeight.w600,
                      color: KrithaColors.textSecondary,
                    ),
                  ),
                  SizedBox(height: KrithaSpacing.s6),
                  TaskTagEditor(
                    selectedTasks: _selectedTasks,
                    onChanged: (next) => setState(() => _selectedTasks = next),
                  ),
                  SizedBox(height: KrithaSpacing.s12),
                  Row(
                    children: [
                      Expanded(
                        child: KrithaFormField(
                          label: 'Temperature',
                          controller: _tempController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      SizedBox(width: KrithaSpacing.s8),
                      Expanded(
                        child: KrithaFormField(
                          label: 'Top P',
                          controller: _topPController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: KrithaSpacing.s8),
                  Row(
                    children: [
                      Expanded(
                        child: KrithaFormField(
                          label: 'Top K',
                          controller: _topKController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                      SizedBox(width: KrithaSpacing.s8),
                      Expanded(
                        child: KrithaFormField(
                          label: 'Max Tokens',
                          controller: _maxTokensController,
                          keyboardType: TextInputType.number,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: KrithaSpacing.s8),
                  KrithaFormField(
                    label: 'Max Thinking Tokens (optional)',
                    controller: _thinkingTokensController,
                    keyboardType: TextInputType.number,
                  ),
                ],
                if (_errorText != null) ...[
                  SizedBox(height: KrithaSpacing.s8),
                  Text(
                    _errorText!,
                    style: TextStyle(
                      fontSize: KrithaText.sizeXs,
                      color: KrithaColors.error,
                    ),
                  ),
                ],
                SizedBox(height: KrithaSpacing.s12),
                Wrap(
                  spacing: KrithaSpacing.s8,
                  runSpacing: KrithaSpacing.s8,
                  children: [
                    if (widget.isLocal && !locked)
                      OutlinedButton(
                        key: ValueKey('manage-setup-${model.id}'),
                        onPressed: _openManageSetup,
                        child: const Text('Manage Artifacts'),
                      ),
                    OutlinedButton.icon(
                      key: ValueKey('delete-model-${model.id}'),
                      onPressed: locked ? null : _deleteModel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: locked
                            ? KrithaColors.textDimmed
                            : KrithaColors.error,
                      ),
                      icon: Icon(
                        locked ? Icons.lock_outline : Icons.delete_outline,
                        size: 16,
                      ),
                      label: const Text('Delete'),
                    ),
                    FilledButton.icon(
                      key: ValueKey('save-model-${model.id}'),
                      onPressed: (locked || _saving || _selectedTasks.isEmpty)
                          ? null
                          : _saveModel,
                      icon: Icon(
                        locked ? Icons.lock_outline : Icons.check,
                        size: 16,
                      ),
                      label: Text(_saving ? 'Saving...' : 'Save'),
                    ),
                  ],
                ),
              ],
            ),
          ),
      ],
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
            KrithaFormField(
              label: 'Model ID',
              controller: _modelIdController,
              errorText: _error,
            ),
            SizedBox(height: KrithaSpacing.s10),
            KrithaFormField(
              label: 'Display name (optional)',
              controller: _displayNameController,
            ),
            SizedBox(height: KrithaSpacing.s10),
            KrithaFormField(
              label: 'Initial temperature',
              controller: _tempController,
              keyboardType: TextInputType.number,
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
