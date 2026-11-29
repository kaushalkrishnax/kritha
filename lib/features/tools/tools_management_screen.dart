import 'dart:async';
import 'dart:convert';

import 'package:drift/drift.dart' show Value;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../data/app_database.dart';
import '../../widgets/back_navigation.dart';
import '../../widgets/create_popup.dart';
import '../../widgets/kritha_form_field.dart';
import '../intelligence/providers/providers.dart';
import '../intelligence/tools/device_tool_executor.dart';
import '../intelligence/tools/tool_embedding_service.dart';
import '../models/widgets/workspace_header.dart';

final toolsListProvider = allToolRowsProvider;

class ToolsManagementScreen extends ConsumerStatefulWidget {
  const ToolsManagementScreen({super.key});

  @override
  ConsumerState<ToolsManagementScreen> createState() =>
      _ToolsManagementScreenState();
}

class _ToolsManagementScreenState extends ConsumerState<ToolsManagementScreen> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  String? _expandedToolId;

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _toggleEnabled(ToolRow tool, bool enabled) async {
    final db = ref.read(databaseProvider);
    await db.setToolEnabled(tool.id, enabled);
    final updated = tool.copyWith(enabled: enabled, updatedAt: DateTime.now());
    ref.invalidate(toolsListProvider);
    ref.invalidate(toolsSyncProvider);
    unawaited(ref.read(toolEmbeddingServiceProvider).upsertToolVector(updated));
  }

  Future<void> _openCreateCustomTool() async {
    final created = await createPopup<ToolRow>(
      context: context,
      builder: (_) => const _CreateCustomToolDialog(),
    );
    if (created == null) return;
    final db = ref.read(databaseProvider);
    final hash = ToolEmbeddingService.computeContentHash(created);
    final withHash = created.copyWith(embeddingContentHash: Value(hash));
    await db.saveTool(withHash);
    ref.invalidate(toolsListProvider);
    ref.invalidate(toolsSyncProvider);
    unawaited(ref.read(toolEmbeddingServiceProvider).upsertToolVector(withHash));
  }

  Future<void> _deleteCustomTool(ToolRow tool) async {
    if (tool.isBuiltIn) return;
    final db = ref.read(databaseProvider);
    await db.deleteTool(tool.id);
    ref.invalidate(toolsListProvider);
    ref.invalidate(toolsSyncProvider);
    unawaited(ref.read(toolEmbeddingServiceProvider).deleteToolVector(tool.id));
  }

  @override
  Widget build(BuildContext context) {
    watchKrithaPalette(context);
    final toolsAsync = ref.watch(toolsListProvider);

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            WorkspaceHeader(
              title: 'Tools',
              onBack: () => goBackOrExit(context),
              actions: [
                FilledButton.icon(
                  onPressed: _openCreateCustomTool,
                  icon: KrithaIcon(
                    icon: HugeIcons.strokeRoundedPlusSign,
                    size: 16,
                  ),
                  label: const Text('New Tool'),
                ),
              ],
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                KrithaSpacing.s16,
                KrithaSpacing.s8,
                KrithaSpacing.s16,
                KrithaSpacing.s8,
              ),
              child: TextField(
                controller: _searchController,
                onChanged: (value) => setState(() => _query = value.trim().toLowerCase()),
                decoration: InputDecoration(
                  hintText: 'Search tools or commands',
                  prefixIcon: Padding(
                    padding: EdgeInsets.all(KrithaSpacing.s12),
                    child: KrithaIcon(
                      icon: HugeIcons.strokeRoundedSearch01,
                      size: 18,
                      color: KrithaColors.textMuted,
                    ),
                  ),
                  suffixIcon: _query.isEmpty
                      ? null
                      : IconButton(
                          onPressed: () {
                            _searchController.clear();
                            setState(() => _query = '');
                          },
                          icon: KrithaIcon(
                            icon: HugeIcons.strokeRoundedCancel01,
                            size: 16,
                          ),
                        ),
                  isDense: true,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(KrithaRadius.base),
                  ),
                ),
              ),
            ),
            Expanded(
              child: toolsAsync.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, _) => Center(child: Text('$error')),
                data: (tools) {
                  final filtered = [
                    for (final tool in tools)
                      if (!tool.isInternal && _matchesQuery(tool, _query)) tool,
                  ];
                  if (filtered.isEmpty) {
                    return Center(
                      child: Text(
                        'No matching tools',
                        style: TextStyle(color: KrithaColors.textMuted),
                      ),
                    );
                  }
                  return ListView.separated(
                    padding: EdgeInsets.all(KrithaSpacing.s16),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) =>
                        SizedBox(height: KrithaSpacing.s10),
                    itemBuilder: (context, index) {
                      final tool = filtered[index];
                      final isExpanded = _expandedToolId == tool.id;
                      return _ToolCard(
                        key: ValueKey('tool-card-${tool.id}'),
                        tool: tool,
                        expanded: isExpanded,
                        onToggleExpand: () => setState(() {
                          _expandedToolId = isExpanded ? null : tool.id;
                        }),
                        onToggleEnabled: (enabled) =>
                            _toggleEnabled(tool, enabled),
                        onDelete: () => _deleteCustomTool(tool),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  bool _matchesQuery(ToolRow tool, String query) {
    if (query.isEmpty) return true;
    return tool.id.toLowerCase().contains(query) ||
        tool.displayName.toLowerCase().contains(query) ||
        tool.description.toLowerCase().contains(query) ||
        tool.commonCommandsJson.toLowerCase().contains(query);
  }
}

class _ToolCard extends ConsumerStatefulWidget {
  const _ToolCard({
    super.key,
    required this.tool,
    required this.expanded,
    required this.onToggleExpand,
    required this.onToggleEnabled,
    required this.onDelete,
  });

  final ToolRow tool;
  final bool expanded;
  final VoidCallback onToggleExpand;
  final ValueChanged<bool> onToggleEnabled;
  final VoidCallback onDelete;

  @override
  ConsumerState<_ToolCard> createState() => _ToolCardState();
}

class _ToolCardState extends ConsumerState<_ToolCard> {
  late final TextEditingController _idController;
  late final TextEditingController _displayNameController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _toolResponseController;
  late final TextEditingController _parametersController;
  late final TextEditingController _actionController;
  late final TextEditingController _runningStatusController;
  late final TextEditingController _completedStatusController;
  late final TextEditingController _commandInputController;
  late List<String> _commands;
  String? _errorText;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _idController = TextEditingController(text: widget.tool.id);
    _displayNameController = TextEditingController(
      text: widget.tool.displayName,
    );
    _descriptionController = TextEditingController(
      text: widget.tool.description,
    );
    _toolResponseController = TextEditingController(
      text: ToolResponseFormatter.previewForTool(widget.tool.id),
    );
    _parametersController = TextEditingController(
      text: widget.tool.parametersJson,
    );
    _actionController = TextEditingController(
      text: _extractAction(widget.tool.actionConfigJson ?? '{}'),
    );
    _runningStatusController = TextEditingController(
      text: widget.tool.runningStatus ?? '',
    );
    _completedStatusController = TextEditingController(
      text: widget.tool.completedStatus ?? '',
    );
    _commandInputController = TextEditingController();
    _commands = List<String>.from(
      ToolEmbeddingService.decodeCommonCommands(widget.tool.commonCommandsJson),
    );
  }

  @override
  void didUpdateWidget(covariant _ToolCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.tool.updatedAt != widget.tool.updatedAt &&
        !widget.expanded) {
      _displayNameController.text = widget.tool.displayName;
      _descriptionController.text = widget.tool.description;
      _parametersController.text = widget.tool.parametersJson;
      _actionController.text = _extractAction(
        widget.tool.actionConfigJson ?? '{}',
      );
      _runningStatusController.text = widget.tool.runningStatus ?? '';
      _completedStatusController.text = widget.tool.completedStatus ?? '';
      _commands = List<String>.from(
        ToolEmbeddingService.decodeCommonCommands(
          widget.tool.commonCommandsJson,
        ),
      );
    }
  }

  @override
  void dispose() {
    _idController.dispose();
    _displayNameController.dispose();
    _descriptionController.dispose();
    _toolResponseController.dispose();
    _parametersController.dispose();
    _actionController.dispose();
    _runningStatusController.dispose();
    _completedStatusController.dispose();
    _commandInputController.dispose();
    super.dispose();
  }

  String _extractAction(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return '${decoded['action'] ?? decoded['url'] ?? ''}';
      }
    } on Object {
      // Ignore malformed JSON.
    }
    return '';
  }

  void _addCommand() {
    final text = _commandInputController.text.trim();
    if (text.isEmpty || _commands.length >= 10) return;
    if (_commands.any((c) => c.toLowerCase() == text.toLowerCase())) {
      _commandInputController.clear();
      return;
    }
    setState(() {
      _commands.add(text);
      _commandInputController.clear();
    });
  }

  Future<void> _save() async {
    final displayName = _displayNameController.text.trim();
    if (displayName.isEmpty) {
      setState(() => _errorText = 'Display name is required.');
      return;
    }

    String parametersJson = widget.tool.parametersJson;
    if (!widget.tool.isBuiltIn) {
      try {
        final decoded = jsonDecode(_parametersController.text.trim());
        if (decoded is! Map) {
          setState(() => _errorText = 'Parameters must be a JSON object.');
          return;
        }
        parametersJson = jsonEncode(decoded);
      } on Object {
        setState(() => _errorText = 'Invalid JSON in parameters schema.');
        return;
      }
    }

    if (!widget.tool.isAbstract && _commands.isEmpty) {
      setState(() {
        _errorText = 'Deterministic tools require at least 1 common command.';
      });
      return;
    }
    setState(() {
      _saving = true;
      _errorText = null;
    });

    final now = DateTime.now();
    final runningStatus = _runningStatusController.text.trim();
    final completedStatus = _completedStatusController.text.trim();
    final updatedBase = widget.tool.copyWith(
      displayName: displayName,
      description: widget.tool.isBuiltIn
          ? widget.tool.description
          : _descriptionController.text.trim(),
      parametersJson: parametersJson,
      commonCommandsJson: jsonEncode(_commands.take(10).toList()),
      actionConfigJson: widget.tool.isBuiltIn
          ? Value(widget.tool.actionConfigJson)
          : Value(jsonEncode({'action': _actionController.text.trim()})),
      runningStatus: Value(runningStatus.isEmpty ? null : runningStatus),
      completedStatus: Value(completedStatus.isEmpty ? null : completedStatus),
      updatedAt: now,
    );
    final hash = ToolEmbeddingService.computeContentHash(updatedBase);
    final updated = updatedBase.copyWith(embeddingContentHash: Value(hash));

    await ref.read(databaseProvider).saveTool(updated);
    ref.invalidate(toolsListProvider);
    ref.invalidate(toolsSyncProvider);
    unawaited(ref.read(toolEmbeddingServiceProvider).upsertToolVector(updated));

    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text('Saved ${updated.displayName}')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final tool = widget.tool;
    return Container(
      decoration: BoxDecoration(
        color: KrithaColors.bgCard,
        borderRadius: BorderRadius.circular(KrithaRadius.base),
        border: Border.all(color: KrithaColors.borderSubtle),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: widget.onToggleExpand,
            borderRadius: BorderRadius.circular(KrithaRadius.base),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: KrithaSpacing.s14,
                vertical: KrithaSpacing.s12,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                tool.displayName,
                                style: TextStyle(
                                  fontSize: KrithaText.sizeSm,
                                  fontWeight: FontWeight.w600,
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            SizedBox(width: KrithaSpacing.s8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: (tool.isBuiltIn
                                        ? KrithaColors.accentBlue
                                        : KrithaColors.success)
                                    .withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(
                                  KrithaRadius.xs,
                                ),
                              ),
                              child: Text(
                                tool.isBuiltIn ? 'Built-in' : 'Custom',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: tool.isBuiltIn
                                      ? KrithaColors.accentBlue
                                      : KrithaColors.success,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: KrithaSpacing.s2),
                        Text(
                          tool.id,
                          style: TextStyle(
                            fontSize: KrithaText.size2xs,
                            color: KrithaColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Switch(
                    value: tool.enabled,
                    onChanged: widget.onToggleEnabled,
                  ),
                  IconButton(
                    key: ValueKey('delete-tool-${tool.id}'),
                    onPressed: tool.isBuiltIn ? null : widget.onDelete,
                    icon: Icon(
                      tool.isBuiltIn
                          ? Icons.lock_outline
                          : Icons.delete_outline,
                      size: 18,
                      color: tool.isBuiltIn
                          ? KrithaColors.textDimmed
                          : KrithaColors.error,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (widget.expanded)
            Padding(
              padding: EdgeInsets.fromLTRB(
                KrithaSpacing.s14,
                0,
                KrithaSpacing.s14,
                KrithaSpacing.s14,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Divider(height: 1),
                  SizedBox(height: KrithaSpacing.s12),
                  KrithaFormField(
                    label: 'Tool ID',
                    controller: _idController,
                    enabled: false,
                    trailing: Icon(
                      Icons.lock_outline,
                      size: 16,
                      color: KrithaColors.textDimmed,
                    ),
                  ),
                  SizedBox(height: KrithaSpacing.s10),
                  KrithaFormField(
                    label: 'Display Name',
                    controller: _displayNameController,
                  ),
                  SizedBox(height: KrithaSpacing.s10),
                  KrithaFormField(
                    label: 'Description',
                    controller: _descriptionController,
                    enabled: !tool.isBuiltIn,
                    maxLines: 2,
                    trailing: tool.isBuiltIn
                        ? Icon(
                            Icons.lock_outline,
                            size: 16,
                            color: KrithaColors.textDimmed,
                          )
                        : null,
                  ),
                  if (!tool.isAbstract) ...[
                    SizedBox(height: KrithaSpacing.s10),
                    KrithaFormField(
                      label: 'Tool Response',
                      controller: _toolResponseController,
                      enabled: false,
                      trailing: Icon(
                        Icons.lock_outline,
                        size: 16,
                        color: KrithaColors.textDimmed,
                      ),
                    ),
                  ],
                  if (!tool.isBuiltIn) ...[
                    SizedBox(height: KrithaSpacing.s10),
                    KrithaFormField(
                      label: 'Action / Webhook URL or Intent URI',
                      controller: _actionController,
                    ),
                    SizedBox(height: KrithaSpacing.s10),
                    KrithaFormField(
                      label: 'Parameters JSON Schema',
                      controller: _parametersController,
                      maxLines: 3,
                    ),
                  ],
                  SizedBox(height: KrithaSpacing.s10),
                  KrithaFormField(
                    label:
                        'Running Status (optional, default: Calling tool: ${tool.id})',
                    controller: _runningStatusController,
                  ),
                  SizedBox(height: KrithaSpacing.s10),
                  KrithaFormField(
                    label:
                        'Completed Status (optional, default: Called tool: ${tool.id})',
                    controller: _completedStatusController,
                  ),
                  SizedBox(height: KrithaSpacing.s12),
                  Text(
                    'Common Commands (${_commands.length}/10)',
                    style: TextStyle(
                      fontSize: KrithaText.sizeXs,
                      fontWeight: FontWeight.w600,
                      color: KrithaColors.textSecondary,
                    ),
                  ),
                  SizedBox(height: KrithaSpacing.s6),
                  if (_commands.isNotEmpty)
                    Wrap(
                      spacing: KrithaSpacing.s6,
                      runSpacing: KrithaSpacing.s6,
                      children: [
                        for (var i = 0; i < _commands.length; i++)
                          Chip(
                            label: Text(
                              _commands[i],
                              style: TextStyle(fontSize: KrithaText.size2xs),
                            ),
                            onDeleted: () => setState(() => _commands.removeAt(i)),
                          ),
                      ],
                    ),
                  if (_commands.length < 10) ...[
                    SizedBox(height: KrithaSpacing.s8),
                    Row(
                      children: [
                        Expanded(
                          child: KrithaFormField(
                            label: 'Add Common Command',
                            controller: _commandInputController,
                            textInputAction: TextInputAction.done,
                            onSubmitted: (_) => _addCommand(),
                          ),
                        ),
                        SizedBox(width: KrithaSpacing.s8),
                        IconButton.filledTonal(
                          onPressed: _addCommand,
                          icon: const Icon(Icons.add),
                        ),
                      ],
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
                  Align(
                    alignment: Alignment.centerRight,
                    child: FilledButton(
                      key: ValueKey('save-tool-${tool.id}'),
                      onPressed:
                          (_saving || (!tool.isAbstract && _commands.isEmpty))
                          ? null
                          : _save,
                      child: Text(_saving ? 'Saving...' : 'Save Changes'),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CreateCustomToolDialog extends StatefulWidget {
  const _CreateCustomToolDialog();

  @override
  State<_CreateCustomToolDialog> createState() =>
      _CreateCustomToolDialogState();
}

class _CreateCustomToolDialogState extends State<_CreateCustomToolDialog> {
  final _idController = TextEditingController();
  final _displayNameController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _actionController = TextEditingController();
  final _parametersController = TextEditingController(
    text: '{"type":"object","properties":{}}',
  );
  final _runningStatusController = TextEditingController();
  final _completedStatusController = TextEditingController();
  final _commandController = TextEditingController();
  final List<String> _commands = [];
  String? _errorText;

  @override
  void dispose() {
    _idController.dispose();
    _displayNameController.dispose();
    _descriptionController.dispose();
    _actionController.dispose();
    _parametersController.dispose();
    _runningStatusController.dispose();
    _completedStatusController.dispose();
    _commandController.dispose();
    super.dispose();
  }

  void _addCommand() {
    final text = _commandController.text.trim();
    if (text.isEmpty || _commands.length >= 10) return;
    setState(() {
      _commands.add(text);
      _commandController.clear();
    });
  }

  void _submit() {
    final id = _idController.text.trim();
    final displayName = _displayNameController.text.trim();
    final description = _descriptionController.text.trim();
    if (!RegExp(r'^[a-z][a-z0-9_]{1,63}$').hasMatch(id)) {
      setState(() {
        _errorText = 'ID must use lowercase letters, numbers, and underscores.';
      });
      return;
    }
    if (displayName.isEmpty || description.isEmpty) {
      setState(() => _errorText = 'Display name and description are required.');
      return;
    }
    String parametersJson;
    try {
      final decoded = jsonDecode(_parametersController.text.trim());
      if (decoded is! Map) {
        setState(() => _errorText = 'Parameters must be a JSON object.');
        return;
      }
      parametersJson = jsonEncode(decoded);
    } on Object {
      setState(() => _errorText = 'Invalid JSON in parameters schema.');
      return;
    }

    final now = DateTime.now();
    final actionTarget = _actionController.text.trim();
    final runningStatus = _runningStatusController.text.trim();
    final completedStatus = _completedStatusController.text.trim();
    final isHttp =
        actionTarget.startsWith('http://') ||
        actionTarget.startsWith('https://');
    Navigator.of(context).pop(
      ToolRow(
        id: id,
        displayName: displayName,
        description: description,
        parametersJson: parametersJson,
        commonCommandsJson: jsonEncode(_commands.take(10).toList()),
        isAbstract: _commands.isEmpty,
        isBuiltIn: false,
        isInternal: false,
        enabled: true,
        regexPattern: null,
        actionType: isHttp ? 'http_webhook' : 'android_intent',
        actionConfigJson: jsonEncode({'action': actionTarget}),
        embeddingContentHash: null,
        runningStatus: runningStatus.isEmpty ? null : runningStatus,
        completedStatus: completedStatus.isEmpty ? null : completedStatus,
        priority: 0,
        createdAt: now,
        updatedAt: now,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return CreatePopup(
      title: 'New Custom Tool',
      actions: [
        PopupSecondaryButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        PopupPrimaryButton(
          label: 'Create',
          onPressed: _submit,
        ),
      ],
      child: SingleChildScrollView(
        padding: EdgeInsets.all(KrithaSpacing.s20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            KrithaFormField(
              label: 'Tool ID (e.g. home_lights)',
              controller: _idController,
            ),
            SizedBox(height: KrithaSpacing.s10),
            KrithaFormField(
              label: 'Display Name',
              controller: _displayNameController,
            ),
            SizedBox(height: KrithaSpacing.s10),
            KrithaFormField(
              label: 'Description',
              controller: _descriptionController,
              maxLines: 2,
            ),
            SizedBox(height: KrithaSpacing.s10),
            KrithaFormField(
              label: 'Webhook URL or Android Intent URI',
              controller: _actionController,
            ),
            SizedBox(height: KrithaSpacing.s10),
            KrithaFormField(
              label: 'Parameters JSON Schema',
              controller: _parametersController,
              maxLines: 3,
            ),
            SizedBox(height: KrithaSpacing.s10),
            KrithaFormField(
              label: 'Running Status (optional, e.g. Opening URL)',
              controller: _runningStatusController,
            ),
            SizedBox(height: KrithaSpacing.s10),
            KrithaFormField(
              label: 'Completed Status (optional, e.g. Opened URL)',
              controller: _completedStatusController,
            ),
            SizedBox(height: KrithaSpacing.s10),
            if (_commands.isNotEmpty) ...[
              Wrap(
                spacing: KrithaSpacing.s6,
                runSpacing: KrithaSpacing.s6,
                children: [
                  for (var i = 0; i < _commands.length; i++)
                    Chip(
                      label: Text(_commands[i]),
                      onDeleted: () => setState(() => _commands.removeAt(i)),
                    ),
                ],
              ),
              SizedBox(height: KrithaSpacing.s8),
            ],
            if (_commands.length < 10)
              Row(
                children: [
                  Expanded(
                    child: KrithaFormField(
                      label: 'Add Common Command',
                      controller: _commandController,
                      textInputAction: TextInputAction.done,
                      onSubmitted: (_) => _addCommand(),
                    ),
                  ),
                  SizedBox(width: KrithaSpacing.s8),
                  IconButton.filledTonal(
                    onPressed: _addCommand,
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            if (_errorText != null) ...[
              SizedBox(height: KrithaSpacing.s10),
              Text(
                _errorText!,
                style: TextStyle(
                  fontSize: KrithaText.sizeXs,
                  color: KrithaColors.error,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
