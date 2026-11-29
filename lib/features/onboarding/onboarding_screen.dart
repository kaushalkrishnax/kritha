import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/providers.dart';
import '../../core/theme.dart';
import '../../models/model_record.dart';
import '../../widgets/kritha_form_field.dart';
import '../intelligence/models/task_registry.dart';
import '../intelligence/providers/provider.dart';
import '../intelligence/providers/providers.dart';
import '../models/active/active_models.dart';
import '../models/catalogue/catalogue_model.dart';
import '../models/model_record_store.dart';
import '../providers/providers_controller.dart';

const _krithaFreeOption = 'kritha-free';

// Three-screen first-time onboarding flow.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen>
    with SingleTickerProviderStateMixin {
  final PageController _pageController = PageController();
  late final AnimationController _entryController;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  String _selectedProviderAlias = _krithaFreeOption;
  final TextEditingController _apiKeyController = TextEditingController();
  String? _providerError;
  bool _savingProvider = false;

  List<DiscoveredModel> _models = const [];
  bool _loadingModels = false;
  bool _showAllModels = false;
  String? _selectedExternalModelId;

  @override
  void initState() {
    super.initState();
    _entryController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    );
    _fadeAnimation = CurvedAnimation(
      parent: _entryController,
      curve: Curves.easeOutCubic,
    );
    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.06),
      end: Offset.zero,
    ).animate(_fadeAnimation);
    _entryController.forward();
  }

  @override
  void dispose() {
    _pageController.dispose();
    _entryController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  Future<void> _goToPage(int page) async {
    await _pageController.animateToPage(
      page,
      duration: KrithaMotion.slow,
      curve: Curves.easeOutCubic,
    );
  }

  Future<void> _skipToChat() async {
    await ref.read(databaseProvider).setOnboardingCompleted(true);
    if (!mounted) return;
    context.go('/chat?spotlight=1');
  }

  Future<void> _openKrithaFreeAuthModal(bool initialSignUp) async {
    var isSignUp = initialSignUp;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setModalState) => Dialog(
          backgroundColor: KrithaColors.bgSurface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(KrithaRadius.lg),
            side: BorderSide(color: KrithaColors.borderSubtle),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Padding(
              padding: EdgeInsets.all(KrithaSpacing.s24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KrithaIcon(
                    icon: HugeIcons.strokeRoundedSparkles,
                    size: 32,
                    color: KrithaColors.accentBlue,
                  ),
                  SizedBox(height: KrithaSpacing.s12),
                  Text(
                    isSignUp ? 'Sign up for Kritha Free' : 'Log in to Kritha',
                    style: TextStyle(
                      fontSize: KrithaText.sizeLg,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  SizedBox(height: KrithaSpacing.s16),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(KrithaSpacing.s16),
                    decoration: BoxDecoration(
                      color: KrithaColors.bgTertiary,
                      borderRadius: BorderRadius.circular(KrithaRadius.base),
                      border: Border.all(color: KrithaColors.borderFaint),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Work in progress',
                          style: TextStyle(
                            fontSize: KrithaText.sizeBase,
                            fontWeight: FontWeight.w600,
                            color: KrithaColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: KrithaSpacing.s4),
                        Text(
                          'Kritha Free accounts and daily Workers AI Neurons are coming soon.',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: KrithaText.sizeXs,
                            color: KrithaColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  SizedBox(height: KrithaSpacing.s16),
                  Divider(height: 1, color: KrithaColors.borderFaint),
                  SizedBox(height: KrithaSpacing.s12),
                  TextButton(
                    onPressed: () => setModalState(() => isSignUp = !isSignUp),
                    child: Text(
                      isSignUp
                          ? 'Already have an account? Log in'
                          : "Don't have an account? Sign up",
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submitProviderStep() async {
    if (_selectedProviderAlias == _krithaFreeOption) {
      await _skipToChat();
      return;
    }
    final key = _apiKeyController.text.trim();
    if (key.isEmpty) {
      setState(() => _providerError = 'Enter an API key or tap Skip.');
      return;
    }
    setState(() {
      _savingProvider = true;
      _providerError = null;
    });
    try {
      final providersState = await ref.read(providersControllerProvider.future);
      final config = providersState.configurationForAlias(_selectedProviderAlias);
      if (config == null) {
        throw StateError('Unknown provider $_selectedProviderAlias');
      }
      await ref
          .read(providersControllerProvider.notifier)
          .saveCredential(config.id, key);
      await _loadModelsForProvider(config.id);
      if (mounted) {
        setState(() => _savingProvider = false);
        await _goToPage(2);
      }
    } on Object catch (error) {
      if (!mounted) return;
      setState(() {
        _savingProvider = false;
        _providerError = '$error';
      });
    }
  }

  Future<void> _loadModelsForProvider(String providerId) async {
    setState(() {
      _loadingModels = true;
      _showAllModels = false;
      _selectedExternalModelId = null;
    });
    try {
      final discovered = await ref
          .read(intelligenceEngineProvider)
          .discoverModelsForProvider(providerId);
      final textModels = [
        for (final item in discovered)
          if (item.tasks.any((t) => t.task == AiTaskId.textGeneration) ||
              item.tasks.isEmpty)
            item,
      ];
      if (!mounted) return;
      setState(() {
        _models = textModels.isNotEmpty
            ? textModels
            : _fallbackModelsFor(_selectedProviderAlias);
        _selectedExternalModelId = _models.firstOrNull?.externalModelId;
        _loadingModels = false;
      });
    } on Object {
      if (!mounted) return;
      final fallback = _fallbackModelsFor(_selectedProviderAlias);
      setState(() {
        _models = fallback;
        _selectedExternalModelId = fallback.firstOrNull?.externalModelId;
        _loadingModels = false;
      });
    }
  }

  List<DiscoveredModel> _fallbackModelsFor(String alias) {
    return switch (alias) {
      'openai' => const [
        DiscoveredModel(externalModelId: 'gpt-4o', displayName: 'GPT-4o'),
        DiscoveredModel(externalModelId: 'gpt-4o-mini', displayName: 'GPT-4o mini'),
        DiscoveredModel(externalModelId: 'gpt-4.1', displayName: 'GPT-4.1'),
        DiscoveredModel(externalModelId: 'o3-mini', displayName: 'o3-mini'),
      ],
      'google-gemini' => const [
        DiscoveredModel(externalModelId: 'gemini-2.5-flash', displayName: 'Gemini 2.5 Flash'),
        DiscoveredModel(externalModelId: 'gemini-2.5-pro', displayName: 'Gemini 2.5 Pro'),
      ],
      'anthropic' => const [
        DiscoveredModel(externalModelId: 'claude-sonnet-4-20250514', displayName: 'Claude Sonnet 4'),
        DiscoveredModel(externalModelId: 'claude-3-5-haiku-20241022', displayName: 'Claude 3.5 Haiku'),
      ],
      'xai' => const [
        DiscoveredModel(externalModelId: 'grok-3', displayName: 'Grok 3'),
        DiscoveredModel(externalModelId: 'grok-3-mini', displayName: 'Grok 3 Mini'),
      ],
      'mistral' => const [
        DiscoveredModel(externalModelId: 'mistral-large-latest', displayName: 'Mistral Large'),
        DiscoveredModel(externalModelId: 'mistral-small-latest', displayName: 'Mistral Small'),
      ],
      'openrouter' => const [
        DiscoveredModel(externalModelId: 'openai/gpt-4o', displayName: 'GPT-4o (OpenRouter)'),
        DiscoveredModel(externalModelId: 'anthropic/claude-sonnet-4', displayName: 'Claude Sonnet 4 (OpenRouter)'),
      ],
      _ => const [],
    };
  }

  Future<void> _finishWithSelectedModel() async {
    final selectedId = _selectedExternalModelId;
    if (selectedId == null) {
      await _skipToChat();
      return;
    }
    final providersState = await ref.read(providersControllerProvider.future);
    final config = providersState.configurationForAlias(_selectedProviderAlias);
    if (config != null) {
      final repo = ref.read(modelRepositoryProvider);
      var record = await repo.findByProviderAndExternal(config.id, selectedId);
      if (record == null) {
        final chosen = _models.firstWhere(
          (m) => m.externalModelId == selectedId,
          orElse: () => DiscoveredModel(
            externalModelId: selectedId,
            displayName: selectedId,
          ),
        );
        final now = DateTime.now();
        record = ModelRecord(
          id: '${config.id}::$selectedId',
          providerId: config.id,
          externalModelId: selectedId,
          displayName: chosen.displayName,
          tasks: const [
            TaskDeclaration(
              task: AiTaskId.textGeneration,
              confidence: TaskMetadataConfidence.explicit,
              source: TaskMetadataSource.provider,
            ),
          ],
          createdAt: now,
          updatedAt: now,
        );
        await repo.saveModel(record);
      }
      await ref
          .read(activeModelsProvider.notifier)
          .assignModel(capability: ModelCapability.text, modelId: record.id);
    }
    await ref.read(databaseProvider).setOnboardingCompleted(true);
    if (!mounted) return;
    context.go('/chat?spotlight=1');
  }

  @override
  Widget build(BuildContext context) {
    watchKrithaPalette(context);
    return Scaffold(
      backgroundColor: KrithaColors.bgBase,
      body: SafeArea(
        child: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildWelcomeScreen(),
            _buildProviderScreen(),
            _buildModelScreen(),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeScreen() {
    return GestureDetector(
      onVerticalDragEnd: (details) {
        if ((details.primaryVelocity ?? 0) < -200) {
          unawaited(_goToPage(1));
        }
      },
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 480),
          child: Padding(
            padding: EdgeInsets.all(KrithaSpacing.s24),
            child: FadeTransition(
              opacity: _fadeAnimation,
              child: SlideTransition(
                position: _slideAnimation,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: KrithaColors.accentBlue.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(KrithaRadius.xl),
                      ),
                      alignment: Alignment.center,
                      child: KrithaIcon(
                        icon: HugeIcons.strokeRoundedSparkles,
                        size: 36,
                        color: KrithaColors.accentBlue,
                      ),
                    ),
                    SizedBox(height: KrithaSpacing.s24),
                    Text(
                      'Welcome to Kritha',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.5,
                      ),
                    ),
                    SizedBox(height: KrithaSpacing.s10),
                    Text(
                      'Your private, multi-provider AI workspace with on-device routing and modular tools.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: KrithaText.sizeBase,
                        color: KrithaColors.textSecondary,
                      ),
                    ),
                    SizedBox(height: KrithaSpacing.s32),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () => _goToPage(1),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(48),
                        ),
                        child: const Text('Get Started'),
                      ),
                    ),
                    SizedBox(height: KrithaSpacing.s12),
                    Text(
                      'Swipe up to continue',
                      style: TextStyle(
                        fontSize: KrithaText.size2xs,
                        color: KrithaColors.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildProviderScreen() {
    final isFree = _selectedProviderAlias == _krithaFreeOption;
    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: SingleChildScrollView(
          padding: EdgeInsets.all(KrithaSpacing.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Connect a Provider',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: _skipToChat,
                    child: const Text('Skip'),
                  ),
                ],
              ),
              SizedBox(height: KrithaSpacing.s8),
              Text(
                'All providers can be added or managed anytime from the sidebar\'s Providers page.',
                style: TextStyle(
                  fontSize: KrithaText.sizeSm,
                  color: KrithaColors.textMuted,
                ),
              ),
              SizedBox(height: KrithaSpacing.s20),
              DropdownButtonFormField<String>(
                initialValue: _selectedProviderAlias,
                decoration: const InputDecoration(
                  labelText: 'Select a Provider',
                ),
                items: const [
                  DropdownMenuItem(
                    value: _krithaFreeOption,
                    child: Text('Kritha Free (Workers AI Neurons)'),
                  ),
                  DropdownMenuItem(value: 'openai', child: Text('OpenAI')),
                  DropdownMenuItem(
                    value: 'google-gemini',
                    child: Text('Google Gemini'),
                  ),
                  DropdownMenuItem(
                    value: 'anthropic',
                    child: Text('Anthropic'),
                  ),
                  DropdownMenuItem(value: 'xai', child: Text('xAI')),
                  DropdownMenuItem(value: 'mistral', child: Text('Mistral')),
                  DropdownMenuItem(
                    value: 'openrouter',
                    child: Text('OpenRouter'),
                  ),
                ],
                onChanged: (value) {
                  if (value == null) return;
                  setState(() {
                    _selectedProviderAlias = value;
                    _providerError = null;
                  });
                },
              ),
              SizedBox(height: KrithaSpacing.s16),
              if (isFree) ...[
                Container(
                  padding: EdgeInsets.all(KrithaSpacing.s16),
                  decoration: BoxDecoration(
                    color: KrithaColors.bgSurface,
                    borderRadius: BorderRadius.circular(KrithaRadius.base),
                    border: Border.all(color: KrithaColors.borderSubtle),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Daily Free Neurons',
                        style: TextStyle(
                          fontSize: KrithaText.sizeSm,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      SizedBox(height: KrithaSpacing.s6),
                      Text(
                        'Start chatting right away with a daily allowance of Cloudflare Workers AI Neurons—no API key required.',
                        style: TextStyle(
                          fontSize: KrithaText.sizeXs,
                          color: KrithaColors.textSecondary,
                        ),
                      ),
                      SizedBox(height: KrithaSpacing.s12),
                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => _openKrithaFreeAuthModal(false),
                              child: const Text('Log in'),
                            ),
                          ),
                          SizedBox(width: KrithaSpacing.s10),
                          Expanded(
                            child: FilledButton(
                              onPressed: () => _openKrithaFreeAuthModal(true),
                              child: const Text('Sign up'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ] else ...[
                KrithaFormField(
                  label: 'API Key',
                  controller: _apiKeyController,
                  obscureText: true,
                  errorText: _providerError,
                ),
              ],
              SizedBox(height: KrithaSpacing.s24),
              FilledButton(
                onPressed: _savingProvider ? null : _submitProviderStep,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: Text(
                  _savingProvider
                      ? 'Saving...'
                      : (isFree ? 'Continue to Chat' : 'Next'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildModelScreen() {
    final visibleModels = _showAllModels
        ? _models
        : _models.take(4).toList(growable: false);
    final hasMore = _models.length > 4 && !_showAllModels;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 480),
        child: Padding(
          padding: EdgeInsets.all(KrithaSpacing.s24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Choose Your Model',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  TextButton(
                    onPressed: _skipToChat,
                    child: const Text('Skip'),
                  ),
                ],
              ),
              SizedBox(height: KrithaSpacing.s8),
              Text(
                'Select the default text model for ${providerDisplayName(_selectedProviderAlias)}.',
                style: TextStyle(
                  fontSize: KrithaText.sizeSm,
                  color: KrithaColors.textMuted,
                ),
              ),
              SizedBox(height: KrithaSpacing.s16),
              Expanded(
                child: _loadingModels
                    ? const Center(child: CircularProgressIndicator())
                    : ListView(
                        children: [
                          for (final model in visibleModels)
                            Padding(
                              padding: EdgeInsets.only(bottom: KrithaSpacing.s8),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(
                                  KrithaRadius.base,
                                ),
                                onTap: () => setState(
                                  () => _selectedExternalModelId =
                                      model.externalModelId,
                                ),
                                child: Container(
                                  padding: EdgeInsets.all(KrithaSpacing.s12),
                                  decoration: BoxDecoration(
                                    color:
                                        _selectedExternalModelId ==
                                            model.externalModelId
                                        ? KrithaColors.accentBlue.withValues(
                                            alpha: 0.12,
                                          )
                                        : KrithaColors.bgSurface,
                                    borderRadius: BorderRadius.circular(
                                      KrithaRadius.base,
                                    ),
                                    border: Border.all(
                                      color:
                                          _selectedExternalModelId ==
                                              model.externalModelId
                                          ? KrithaColors.accentBlue
                                          : KrithaColors.borderSubtle,
                                    ),
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              model.displayName,
                                              style: TextStyle(
                                                fontSize: KrithaText.sizeSm,
                                                fontWeight: FontWeight.w600,
                                              ),
                                            ),
                                            Text(
                                              model.externalModelId,
                                              style: TextStyle(
                                                fontSize: KrithaText.size2xs,
                                                color: KrithaColors.textMuted,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                      if (_selectedExternalModelId ==
                                          model.externalModelId)
                                        KrithaIcon(
                                          icon: HugeIcons
                                              .strokeRoundedCheckmarkCircle02,
                                          size: 20,
                                          color: KrithaColors.accentBlue,
                                        ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          if (hasMore)
                            TextButton(
                              onPressed: () =>
                                  setState(() => _showAllModels = true),
                              child: Text('Show more (${_models.length - 4})'),
                            ),
                        ],
                      ),
              ),
              SizedBox(height: KrithaSpacing.s12),
              FilledButton(
                onPressed: _selectedExternalModelId == null
                    ? null
                    : _finishWithSelectedModel,
                style: FilledButton.styleFrom(
                  minimumSize: const Size.fromHeight(48),
                ),
                child: const Text('Next'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
