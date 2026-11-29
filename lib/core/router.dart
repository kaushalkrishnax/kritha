import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../features/chat/chat_screen.dart';
import '../features/models/custom_catalogue_screen.dart';
import '../features/models/explore_models_screen.dart';
import '../features/models/model_details_screen.dart';
import '../features/models/models_screen.dart';
import '../features/models/models_workspace_scaffold.dart';
import '../features/onboarding/onboarding_screen.dart';
import '../features/overlay/kritha_overlay_screen.dart';
import '../features/providers/providers_screen.dart';
import '../features/settings/local_assistant_setup_screen.dart';
import '../features/settings/settings_screen.dart';
import '../features/tools/tools_management_screen.dart';
import 'providers.dart';

final routerProvider = Provider<GoRouter>((ref) {
  final database = ref.watch(databaseProvider);
  var checkedInitialOnboarding = false;
  final router = GoRouter(
    initialLocation: '/chat',
    redirect: (context, state) async {
      if (!checkedInitialOnboarding && state.matchedLocation == '/chat') {
        checkedInitialOnboarding = true;
        final completed = await database.onboardingCompleted();
        if (!completed) return '/onboarding';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/onboarding',
        builder: (context, state) => const OnboardingScreen(),
      ),
      GoRoute(
        path: '/chat',
        builder: (context, state) => ChatScreen(
          showOnboardingSpotlight: state.uri.queryParameters['spotlight'] == '1',
        ),
      ),
      GoRoute(
        path: '/models',
        redirect: (context, state) =>
            ModelsWorkspaceDestination.active.location,
      ),
      GoRoute(
        path: '/models/active',
        pageBuilder: (context, state) => NoTransitionPage(
          child: const ModelsScreen(
            destination: ModelsWorkspaceDestination.active,
          ),
        ),
      ),
      GoRoute(
        path: '/models/providers',
        pageBuilder: (context, state) => NoTransitionPage(
          child: const ModelsScreen(
            destination: ModelsWorkspaceDestination.providers,
          ),
        ),
      ),
      GoRoute(
        path: '/models/explore',
        builder: (context, state) => const ExploreModelsScreen(),
      ),
      GoRoute(
        path: '/models/custom',
        builder: (context, state) => const CustomCatalogueScreen(),
      ),
      GoRoute(
        path: '/models/details',
        builder: (context, state) =>
            ModelDetailsScreen(modelId: state.uri.queryParameters['id'] ?? ''),
      ),
      GoRoute(
        path: '/providers',
        builder: (context, state) => const ProvidersScreen(),
      ),
      GoRoute(
        path: '/settings',
        builder: (context, state) => const SettingsScreen(),
      ),
      GoRoute(
        path: '/settings/local-assistant',
        builder: (context, state) => const LocalAssistantSetupScreen(),
      ),
      GoRoute(
        path: '/tools',
        builder: (context, state) => const ToolsManagementScreen(),
      ),
      GoRoute(
        path: '/overlay',
        builder: (context, state) => const KrithaOverlayScreen(),
      ),
    ],
  );
  ref.onDispose(router.dispose);
  return router;
});
