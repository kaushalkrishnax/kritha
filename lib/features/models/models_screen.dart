import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import 'active_models_content.dart';
import 'models_workspace_scaffold.dart';
import 'provider_models_content.dart';

/// Unified Models workspace; destinations swap below a stable header.
class ModelsScreen extends ConsumerStatefulWidget {
  const ModelsScreen({super.key, required this.destination});

  final ModelsWorkspaceDestination destination;

  @override
  ConsumerState<ModelsScreen> createState() => _ModelsScreenState();
}

class _ModelsScreenState extends ConsumerState<ModelsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(
        ref.read(lastModelsDestinationProvider.notifier).remember(widget.destination),
      );
    });
  }

  @override
  void didUpdateWidget(covariant ModelsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.destination != widget.destination) {
      unawaited(
        ref.read(lastModelsDestinationProvider.notifier).remember(widget.destination),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ModelsWorkspaceScaffold(
      destination: widget.destination,
      onDestinationSelected: (next) {
        if (next == widget.destination) return;
        unawaited(
          ref.read(lastModelsDestinationProvider.notifier).remember(next),
        );
        context.replace(next.location);
      },
      child: widget.destination == ModelsWorkspaceDestination.active
          ? const ActiveModelsContent()
          : const ProviderModelsContent(),
    );
  }
}
