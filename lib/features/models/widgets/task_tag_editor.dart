import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme.dart';
import '../../../widgets/create_popup.dart';
import '../../intelligence/models/task_registry.dart';
import '../setup/action_preferences.dart';

// Canonical task IDs available for manual remote model creation and local variants.
const canonicalEditableTaskIds = <AiTaskId>[
  AiTaskId.textGeneration,
  AiTaskId.imageTextToText,
  AiTaskId.videoTextToText,
  AiTaskId.audioUnderstanding,
  AiTaskId.automaticSpeechRecognition,
  AiTaskId.textToSpeech,
  AiTaskId.textToImage,
  AiTaskId.videoGeneration,
];

// Chip/pill task tag editor with space-to-commit input and duplicate prevention.
class TaskTagEditor extends StatefulWidget {
  const TaskTagEditor({
    super.key,
    required this.selectedTasks,
    required this.onChanged,
  });

  final List<AiTaskId> selectedTasks;
  final ValueChanged<List<AiTaskId>> onChanged;

  @override
  State<TaskTagEditor> createState() => _TaskTagEditorState();
}

class _TaskTagEditorState extends State<TaskTagEditor> {
  final _inputController = TextEditingController();
  String? _errorText;

  @override
  void dispose() {
    _inputController.dispose();
    super.dispose();
  }

  void _commitRaw(String raw) {
    final token = raw.trim();
    if (token.isEmpty) return;
    final matched = _matchTaskId(token);
    if (matched == null) {
      setState(() => _errorText = 'Unknown task tag "$token".');
      return;
    }
    if (widget.selectedTasks.contains(matched)) {
      _inputController.clear();
      setState(() => _errorText = null);
      return;
    }
    _inputController.clear();
    setState(() => _errorText = null);
    widget.onChanged([...widget.selectedTasks, matched]);
  }

  AiTaskId? _matchTaskId(String raw) {
    final normalized = raw.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
    for (final task in canonicalEditableTaskIds) {
      final idNorm = task.id.toLowerCase().replaceAll(RegExp(r'[\s_-]+'), '');
      final nameNorm = task.name.toLowerCase();
      final displayNorm = task.displayName.toLowerCase().replaceAll(
        RegExp(r'[\s_-]+'),
        '',
      );
      if (normalized == idNorm ||
          normalized == nameNorm ||
          normalized == displayNorm) {
        return task;
      }
    }
    return null;
  }

  void _removeTask(AiTaskId task) {
    widget.onChanged([
      for (final item in widget.selectedTasks)
        if (item != task) item,
    ]);
  }

  void _addTask(AiTaskId task) {
    if (widget.selectedTasks.contains(task)) return;
    setState(() => _errorText = null);
    widget.onChanged([...widget.selectedTasks, task]);
  }

  @override
  Widget build(BuildContext context) {
    final remaining = [
      for (final task in canonicalEditableTaskIds)
        if (!widget.selectedTasks.contains(task)) task,
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.selectedTasks.isEmpty)
          Text(
            'Select at least one canonical task tag.',
            style: TextStyle(
              fontSize: KrithaText.sizeXs,
              color: KrithaColors.error,
            ),
          )
        else
          Wrap(
            spacing: KrithaSpacing.s6,
            runSpacing: KrithaSpacing.s6,
            children: [
              for (final task in widget.selectedTasks)
                InputChip(
                  label: Text(
                    task.displayName,
                    style: TextStyle(fontSize: KrithaText.sizeXs),
                  ),
                  deleteIcon: KrithaIcon(
                    icon: HugeIcons.strokeRoundedX,
                    size: 14,
                    color: KrithaColors.textSecondary,
                  ),
                  onDeleted: () => _removeTask(task),
                ),
            ],
          ),
        SizedBox(height: KrithaSpacing.s8),
        TextField(
          controller: _inputController,
          decoration: InputDecoration(
            hintText: 'Type task tag and press Space (e.g. textGeneration)',
            errorText: _errorText,
          ),
          onChanged: (value) {
            if (value.endsWith(' ')) {
              _commitRaw(value);
            }
          },
          onSubmitted: _commitRaw,
        ),
        if (remaining.isNotEmpty) ...[
          SizedBox(height: KrithaSpacing.s8),
          Wrap(
            spacing: KrithaSpacing.s6,
            runSpacing: KrithaSpacing.s6,
            children: [
              for (final task in remaining)
                ActionChip(
                  label: Text(
                    '+ ${task.displayName}',
                    style: TextStyle(fontSize: KrithaText.size2xs),
                  ),
                  onPressed: () => _addTask(task),
                ),
            ],
          ),
        ],
      ],
    );
  }
}

// Prompts before saving task-tag edits unless the user suppressed the warning.
Future<bool> confirmTaskTagSave(BuildContext context, WidgetRef ref) async {
  final store = ref.read(actionPreferenceStoreProvider);
  if (await store.confirmationSuppressed(
    ActionPreferenceKeys.taskTagEditConfirmation,
  )) {
    return true;
  }
  if (!context.mounted) return false;

  var dontAskAgain = false;
  final confirmed = await createPopup<bool>(
    context: context,
    builder: (dialogContext) => StatefulBuilder(
      builder: (context, setState) => CreatePopup(
        title: 'Confirm capability tags?',
        actions: [
          PopupSecondaryButton(
            label: 'Cancel',
            onPressed: () => Navigator.of(dialogContext).pop(false),
          ),
          PopupPrimaryButton(
            label: 'Save tags',
            onPressed: () => Navigator.of(dialogContext).pop(true),
          ),
        ],
        child: Padding(
          padding: EdgeInsets.all(KrithaSpacing.s20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Incorrect capability tags can cause runtime or API errors if requests send unsupported modalities.',
              ),
              SizedBox(height: KrithaSpacing.s12),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                value: dontAskAgain,
                onChanged: (value) =>
                    setState(() => dontAskAgain = value ?? false),
                title: Text(
                  "Don't ask again",
                  style: TextStyle(fontSize: KrithaText.sizeSm),
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  if (confirmed == true && dontAskAgain) {
    await store.setConfirmationSuppressed(
      ActionPreferenceKeys.taskTagEditConfirmation,
      true,
    );
  }
  return confirmed == true;
}
