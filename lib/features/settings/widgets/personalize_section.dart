import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/providers.dart';
import '../../../core/theme.dart';
import '../../../services/memory_store.dart';
import '../../../services/personalization_settings.dart';
import '../../../widgets/create_popup.dart';
import 'settings_primitives.dart';
import 'theme_section.dart';

class PersonalizeControl extends ConsumerWidget {
  const PersonalizeControl({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(personalizationProvider);
    final theme = ref.watch(themePreferenceProvider);
    final name = settings.userName.trim();
    final detailsSubtitle = name.isNotEmpty
        ? 'Name: $name${settings.hasPersonalDetails ? ' • Shared with Kritha' : ''}'
        : 'Optional name, interests, and extra context.';
    final instructionsSubtitle = settings.isDefaultPrompt
        ? 'Default Kritha assistant prompt.'
        : 'Custom system prompt active.';

    return SettingsCard(
      child: Column(
        children: [
          SettingsActionRow(
            icon: HugeIcons.strokeRoundedUserGroup,
            label: 'Personal Details',
            description: detailsSubtitle,
            onTap: () => createPopup<void>(
              context: context,
              builder: (_) => const _PersonalDetailsDialog(),
            ),
          ),
          const SettingsRowDivider(),
          SettingsActionRow(
            icon: HugeIcons.strokeRoundedEdit03,
            label: 'AI Instructions',
            description: instructionsSubtitle,
            onTap: () => createPopup<void>(
              context: context,
              builder: (_) => const _AiInstructionsDialog(),
            ),
          ),
          const SettingsRowDivider(),
          SettingsActionRow(
            icon: HugeIcons.strokeRoundedSparkles,
            label: 'Theme',
            description: themePreferenceLabel(theme),
            onTap: () => showThemeSelectorDialog(context),
          ),
          const SettingsRowDivider(),
          const _MemoriesActionRow(),
        ],
      ),
    );
  }
}

class _PersonalDetailsDialog extends ConsumerStatefulWidget {
  const _PersonalDetailsDialog();

  @override
  ConsumerState<_PersonalDetailsDialog> createState() =>
      _PersonalDetailsDialogState();
}

class _PersonalDetailsDialogState
    extends ConsumerState<_PersonalDetailsDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _interestsController;
  late final TextEditingController _extrasController;

  @override
  void initState() {
    super.initState();
    final current = ref.read(personalizationProvider);
    _nameController = TextEditingController(text: current.userName);
    _interestsController = TextEditingController(text: current.interests);
    _extrasController = TextEditingController(text: current.extras);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _interestsController.dispose();
    _extrasController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref
        .read(personalizationProvider.notifier)
        .setPersonalDetails(
          userName: _nameController.text,
          interests: _interestsController.text,
          extras: _extrasController.text,
        );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return CreatePopup(
      title: 'Personal Details',
      subtitle: 'Included with your chat context.',
      actions: [
        PopupSecondaryButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        PopupPrimaryButton(label: 'Save', onPressed: _save),
      ],
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: KrithaSpacing.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _nameController,
              textCapitalization: TextCapitalization.words,
              decoration: InputDecoration(
                labelText: 'Name',
                hintText: 'Your name',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(KrithaRadius.sm),
                ),
              ),
            ),
            SizedBox(height: KrithaSpacing.s12),
            TextField(
              controller: _interestsController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Interests',
                hintText: 'e.g. Flutter, local AI, photography',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(KrithaRadius.sm),
                ),
              ),
            ),
            SizedBox(height: KrithaSpacing.s12),
            TextField(
              controller: _extrasController,
              minLines: 3,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Extras',
                hintText: 'Role, preferred style, or anything else helpful',
                alignLabelWithHint: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(KrithaRadius.sm),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AiInstructionsDialog extends ConsumerStatefulWidget {
  const _AiInstructionsDialog();

  @override
  ConsumerState<_AiInstructionsDialog> createState() =>
      _AiInstructionsDialogState();
}

class _AiInstructionsDialogState extends ConsumerState<_AiInstructionsDialog> {
  late final TextEditingController _promptController;

  @override
  void initState() {
    super.initState();
    _promptController = TextEditingController(
      text: ref.read(personalizationProvider).systemPrompt,
    );
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    await ref
        .read(personalizationProvider.notifier)
        .setSystemPrompt(_promptController.text);
    if (mounted) Navigator.of(context).pop();
  }

  void _resetToDefault() {
    _promptController.text = PersonalizationSettings.defaultSystemPrompt;
  }

  @override
  Widget build(BuildContext context) {
    return CreatePopup(
      title: 'AI Instructions',
      subtitle: 'Seeded as the system message at the top of every turn.',
      footer: Row(
        children: [
          PopupSecondaryButton(label: 'Reset', onPressed: _resetToDefault),
          const Spacer(),
          PopupSecondaryButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(context).pop(),
          ),
          SizedBox(width: KrithaSpacing.s8),
          PopupPrimaryButton(label: 'Save', onPressed: _save),
        ],
      ),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: KrithaSpacing.s20),
        child: TextField(
          controller: _promptController,
          minLines: 7,
          maxLines: 14,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: 'Enter system instructions for Kritha…',
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(KrithaRadius.sm),
            ),
          ),
        ),
      ),
    );
  }
}

class _MemoriesActionRow extends StatefulWidget {
  const _MemoriesActionRow();

  @override
  State<_MemoriesActionRow> createState() => _MemoriesActionRowState();
}

class _MemoriesActionRowState extends State<_MemoriesActionRow> {
  int? _count;

  @override
  void initState() {
    super.initState();
    MemoryStore.revision.addListener(_refreshCount);
    _refreshCount();
  }

  @override
  void dispose() {
    MemoryStore.revision.removeListener(_refreshCount);
    super.dispose();
  }

  Future<void> _refreshCount() async {
    final all = await MemoryStore.loadAll();
    if (!mounted) return;
    setState(() => _count = all.length);
  }

  @override
  Widget build(BuildContext context) {
    final count = _count;
    final description = count == null || count == 0
        ? 'Remember facts and preferences across chats.'
        : '$count saved ${count == 1 ? 'memory' : 'memories'} across chats.';

    return SettingsActionRow(
      icon: HugeIcons.strokeRoundedAiBrain03,
      label: 'Memories',
      description: description,
      onTap: () => createPopup<void>(
        context: context,
        builder: (_) => const _MemoriesDialog(),
      ),
    );
  }
}

class _MemoriesDialog extends StatefulWidget {
  const _MemoriesDialog();

  @override
  State<_MemoriesDialog> createState() => _MemoriesDialogState();
}

class _MemoriesDialogState extends State<_MemoriesDialog> {
  final TextEditingController _searchController = TextEditingController();
  Map<String, String> _memories = const <String, String>{};
  bool _loading = true;
  String _query = '';

  @override
  void initState() {
    super.initState();
    MemoryStore.revision.addListener(_load);
    _load();
  }

  @override
  void dispose() {
    MemoryStore.revision.removeListener(_load);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final loaded = await MemoryStore.loadAll();
    if (!mounted) return;
    setState(() {
      _memories = loaded;
      _loading = false;
    });
  }

  Future<void> _openEditor({String? initialKey, String? initialValue}) async {
    await createPopup<void>(
      context: context,
      builder: (_) => _MemoryEditorDialog(
        initialKey: initialKey,
        initialValue: initialValue,
      ),
    );
  }

  Future<void> _confirmClearAll() async {
    final confirmed = await createPopup<bool>(
      context: context,
      maxWidth: 400,
      builder: (ctx) => CreatePopup(
        title: 'Clear All Memories',
        subtitle: 'This removes every saved memory from this device.',
        actions: [
          PopupSecondaryButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          PopupPrimaryButton(
            label: 'Clear All',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: const SizedBox.shrink(),
      ),
    );
    if (confirmed == true) {
      await MemoryStore.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final lowerQuery = _query.trim().toLowerCase();
    final entries = _memories.entries.where((entry) {
      if (lowerQuery.isEmpty) return true;
      return entry.key.toLowerCase().contains(lowerQuery) ||
          entry.value.toLowerCase().contains(lowerQuery);
    }).toList();

    return CreatePopup(
      title: 'Memories',
      subtitle: 'Saved facts and preferences Kritha recalls across chats.',
      footer: Row(
        children: [
          if (_memories.isNotEmpty)
            PopupSecondaryButton(
              label: 'Clear All',
              onPressed: _confirmClearAll,
            ),
          const Spacer(),
          PopupSecondaryButton(
            label: 'Add',
            onPressed: () => _openEditor(),
          ),
          SizedBox(width: KrithaSpacing.s8),
          PopupPrimaryButton(
            label: 'Done',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: KrithaSpacing.s20),
        child: _loading
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 32),
                child: Center(child: CircularProgressIndicator()),
              )
            : _memories.isEmpty
            ? Padding(
                padding: EdgeInsets.symmetric(vertical: KrithaSpacing.s24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    KrithaIcon(
                      icon: HugeIcons.strokeRoundedAiBrain03,
                      size: 32,
                      color: KrithaColors.textMuted,
                    ),
                    SizedBox(height: KrithaSpacing.s12),
                    Text(
                      'No memories saved yet',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        color: KrithaColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: KrithaSpacing.s4),
                    Text(
                      'Ask Kritha to remember something in chat, or tap Add.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: KrithaText.sizeXs,
                        color: KrithaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              )
            : ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 380),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: (value) => setState(() => _query = value),
                      decoration: InputDecoration(
                        hintText: 'Search memories…',
                        isDense: true,
                        prefixIcon: Padding(
                          padding: EdgeInsets.all(10),
                          child: KrithaIcon(
                            icon: HugeIcons.strokeRoundedSearch01,
                            size: KrithaIcons.md,
                            color: KrithaColors.textMuted,
                          ),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(KrithaRadius.sm),
                        ),
                      ),
                    ),
                    SizedBox(height: KrithaSpacing.s12),
                    Flexible(
                      child: entries.isEmpty
                          ? Padding(
                              padding: EdgeInsets.symmetric(
                                vertical: KrithaSpacing.s20,
                              ),
                              child: Text(
                                'No memories match "$_query".',
                                style: TextStyle(
                                  fontSize: KrithaText.sizeSm,
                                  color: KrithaColors.textMuted,
                                ),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              itemCount: entries.length,
                              separatorBuilder: (_, _) =>
                                  SizedBox(height: KrithaSpacing.s8),
                              itemBuilder: (context, index) {
                                final entry = entries[index];
                                return Material(
                                  color: KrithaColors.bgPrimary,
                                  borderRadius: BorderRadius.circular(
                                    KrithaRadius.sm,
                                  ),
                                  child: InkWell(
                                    onTap: () => _openEditor(
                                      initialKey: entry.key,
                                      initialValue: entry.value,
                                    ),
                                    borderRadius: BorderRadius.circular(
                                      KrithaRadius.sm,
                                    ),
                                    child: Container(
                                      padding: EdgeInsets.fromLTRB(
                                        KrithaSpacing.s12,
                                        KrithaSpacing.s10,
                                        KrithaSpacing.s6,
                                        KrithaSpacing.s10,
                                      ),
                                      decoration: BoxDecoration(
                                        borderRadius: BorderRadius.circular(
                                          KrithaRadius.sm,
                                        ),
                                        border: Border.all(
                                          color: KrithaColors.borderSubtle,
                                        ),
                                      ),
                                      child: Row(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Expanded(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  entry.key,
                                                  style: TextStyle(
                                                    fontSize:
                                                        KrithaText.sizeSm,
                                                    fontWeight: FontWeight.w600,
                                                    color: KrithaColors
                                                        .textPrimary,
                                                  ),
                                                ),
                                                SizedBox(
                                                  height: KrithaSpacing.s4,
                                                ),
                                                Text(
                                                  entry.value,
                                                  style: TextStyle(
                                                    fontSize:
                                                        KrithaText.sizeXs,
                                                    color: KrithaColors
                                                        .textSecondary,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                          IconButton(
                                            tooltip: 'Delete memory',
                                            onPressed: () =>
                                                MemoryStore.delete(entry.key),
                                            icon: KrithaIcon(
                                              icon: HugeIcons
                                                  .strokeRoundedDelete02,
                                              size: KrithaIcons.md,
                                              color: KrithaColors.textMuted,
                                            ),
                                            visualDensity:
                                                VisualDensity.compact,
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }
}

class _MemoryEditorDialog extends StatefulWidget {
  const _MemoryEditorDialog({this.initialKey, this.initialValue});

  final String? initialKey;
  final String? initialValue;

  @override
  State<_MemoryEditorDialog> createState() => _MemoryEditorDialogState();
}

class _MemoryEditorDialogState extends State<_MemoryEditorDialog> {
  late final TextEditingController _keyController;
  late final TextEditingController _valueController;
  String? _error;

  bool get _isEditing => widget.initialKey != null;

  @override
  void initState() {
    super.initState();
    _keyController = TextEditingController(text: widget.initialKey ?? '');
    _valueController = TextEditingController(text: widget.initialValue ?? '');
  }

  @override
  void dispose() {
    _keyController.dispose();
    _valueController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final key = _keyController.text.trim();
    final value = _valueController.text.trim();
    if (key.isEmpty || value.isEmpty) {
      setState(() => _error = 'Both key and value are required.');
      return;
    }
    if (_isEditing && widget.initialKey != key) {
      await MemoryStore.delete(widget.initialKey!);
    }
    await MemoryStore.save(key, value);
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return CreatePopup(
      title: _isEditing ? 'Edit Memory' : 'Add Memory',
      subtitle: 'Stored locally on this device.',
      actions: [
        PopupSecondaryButton(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(),
        ),
        PopupPrimaryButton(label: 'Save', onPressed: _save),
      ],
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(horizontal: KrithaSpacing.s20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _keyController,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Key *',
                hintText: 'e.g. preferred_editor',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(KrithaRadius.sm),
                ),
              ),
            ),
            SizedBox(height: KrithaSpacing.s12),
            TextField(
              controller: _valueController,
              minLines: 2,
              maxLines: 5,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Value *',
                hintText: 'e.g. Neovim with dark theme',
                alignLabelWithHint: true,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(KrithaRadius.sm),
                ),
              ),
            ),
            if (_error != null) ...[
              SizedBox(height: KrithaSpacing.s8),
              Text(
                _error!,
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
