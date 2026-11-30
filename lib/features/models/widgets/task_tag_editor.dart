import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/capability_colors.dart';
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

// Compact, curved selectable canonical task tag pills.
class TaskTagEditor extends StatelessWidget {
  const TaskTagEditor({
    super.key,
    required this.selectedTasks,
    required this.onChanged,
  });

  final List<AiTaskId> selectedTasks;
  final ValueChanged<List<AiTaskId>> onChanged;

  void _toggle(AiTaskId task) {
    if (selectedTasks.contains(task)) {
      onChanged([
        for (final item in selectedTasks)
          if (item != task) item,
      ]);
    } else {
      onChanged([...selectedTasks, task]);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (selectedTasks.isEmpty) ...[
          Text(
            'Select at least one canonical task tag.',
            style: TextStyle(
              fontSize: KrithaText.sizeXs,
              color: KrithaColors.error,
            ),
          ),
          SizedBox(height: KrithaSpacing.s6),
        ],
        Wrap(
          spacing: KrithaSpacing.s6,
          runSpacing: KrithaSpacing.s6,
          children: [
            for (final task in canonicalEditableTaskIds)
              _SelectableTaskPill(
                label: task.displayName,
                accentColor: taskColor(task),
                selected: selectedTasks.contains(task),
                onTap: () => _toggle(task),
              ),
          ],
        ),
      ],
    );
  }
}

class _SelectableTaskPill extends StatelessWidget {
  const _SelectableTaskPill({
    required this.label,
    required this.accentColor,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final Color accentColor;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final bgColor = selected
        ? accentColor.withValues(alpha: 0.14)
        : KrithaColors.bgSecondary.withValues(alpha: 0.55);
    final borderColor = selected
        ? accentColor.withValues(alpha: 0.55)
        : KrithaColors.borderSubtle;
    final textColor = selected ? accentColor : KrithaColors.textMuted;

    return Material(
      color: bgColor,
      shape: StadiumBorder(side: BorderSide(color: borderColor)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: KrithaSpacing.s10,
            vertical: KrithaSpacing.s6,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: KrithaText.size2xs,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: textColor,
            ),
          ),
        ),
      ),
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
