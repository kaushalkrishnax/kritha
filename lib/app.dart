import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/providers.dart';
import 'core/router.dart';
import 'core/theme.dart';
import 'features/intelligence/providers/providers.dart';
import 'services/wake_word_controller.dart';
import 'widgets/back_navigation.dart';

class KrithaApp extends ConsumerStatefulWidget {
  const KrithaApp({super.key});

  @override
  ConsumerState<KrithaApp> createState() => _KrithaAppState();
}

class _KrithaAppState extends ConsumerState<KrithaApp> {
  late final AppLifecycleListener _lifecycleListener;

  @override
  void initState() {
    super.initState();
    Future.microtask(() {
      if (mounted) unawaited(ref.read(toolsSyncProvider.future));
    });
    _lifecycleListener = AppLifecycleListener(
      onResume: () {
        if (mounted) {
          unawaited(
            ref.read(toolEmbeddingServiceProvider).syncStaleOrMissingTools(),
          );
        }
      },
    );
  }

  @override
  void dispose() {
    _lifecycleListener.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final preference = ref.watch(themePreferenceProvider);
    ref.watch(wakeWordCoordinatorProvider);

    KrithaColors.setLightMode(false);
    final darkTheme = buildKrithaTheme();

    KrithaColors.setLightMode(true);
    final lightTheme = buildKrithaTheme();

    return MaterialApp.router(
      title: 'Kritha',
      debugShowCheckedModeBanner: false,
      theme: lightTheme,
      darkTheme: darkTheme,
      themeMode: preference.themeMode,
      themeAnimationStyle: AnimationStyle.noAnimation,
      builder: (context, child) {
        watchKrithaPalette(context);
        return DefaultTextStyle.merge(
          style: Theme.of(context).textTheme.bodyMedium!,
          child: CallbackShortcuts(
            bindings: {
              const SingleActivator(LogicalKeyboardKey.escape): () =>
                  goBackOrExitRouter(ref.read(routerProvider)),
            },
            child: child ?? SizedBox.shrink(),
          ),
        );
      },
      routerConfig: ref.watch(routerProvider),
    );
  }
}
