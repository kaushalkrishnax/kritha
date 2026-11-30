import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:hugeicons/hugeicons.dart';
import 'package:material_ui/material_ui.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/theme.dart';
import '../../../services/wake_word_bridge.dart';

const _permissionsPromptSeenKey = 'permissions_prompt_seen_v1';

class _PermissionItemSpec {
  const _PermissionItemSpec({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.color,
    this.isSystemSetting = false,
    this.isRequired = false,
  });

  final String id;
  final String title;
  final String description;
  final List<List<dynamic>> icon;
  final Color color;
  final bool isSystemSetting;
  final bool isRequired;
}

List<_PermissionItemSpec> get _permissionSpecs => [
  _PermissionItemSpec(
    id: 'default_assistant',
    title: 'Default Assistant App',
    description:
        'Required for Hey Kritha wake word and long-press home shortcut.',
    icon: HugeIcons.strokeRoundedSparkles,
    color: KrithaColors.accentLightBlue,
    isSystemSetting: true,
    isRequired: true,
  ),
  _PermissionItemSpec(
    id: 'microphone',
    title: 'Microphone',
    description: 'Used for voice dictation, Live Talk, and wake word.',
    icon: HugeIcons.strokeRoundedMic01,
    color: KrithaColors.success,
    isRequired: true,
  ),
  _PermissionItemSpec(
    id: 'notifications',
    title: 'Notifications',
    description: 'Allows reading notifications and background alerts.',
    icon: HugeIcons.strokeRoundedNotification01,
    color: KrithaColors.warning,
    isRequired: true,
  ),
  _PermissionItemSpec(
    id: 'overlay',
    title: 'Display Over Other Apps',
    description: 'Shows the floating Kritha assistant when summoned.',
    icon: HugeIcons.strokeRoundedLayers01,
    color: KrithaColors.accentBlue,
    isSystemSetting: true,
  ),
  _PermissionItemSpec(
    id: 'contacts',
    title: 'Contacts',
    description: 'Helps look up contacts for calls and messages.',
    icon: HugeIcons.strokeRoundedUserMultiple,
    color: KrithaColors.accentLightBlue,
  ),
  _PermissionItemSpec(
    id: 'calendar',
    title: 'Calendar',
    description: 'Lets Kritha read and create calendar events.',
    icon: HugeIcons.strokeRoundedCalendar03,
    color: KrithaColors.success,
  ),
  _PermissionItemSpec(
    id: 'phone',
    title: 'Phone, SMS & Call Logs',
    description: 'Allows placing calls, sending SMS, and checking call logs.',
    icon: HugeIcons.strokeRoundedCall,
    color: KrithaColors.warning,
  ),
  _PermissionItemSpec(
    id: 'accessibility',
    title: 'Accessibility',
    description: 'Enables screen reading and UI automation actions.',
    icon: HugeIcons.strokeRoundedShieldKey,
    color: KrithaColors.accentBlue,
    isSystemSetting: true,
  ),
];

/// Shows the uncluttered Permissions bottom sheet and returns when dismissed.
Future<void> showPermissionsSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => const PermissionsSheet(),
  );
}

class PermissionsSheet extends StatefulWidget {
  const PermissionsSheet({super.key});

  /// Shows the permissions sheet once after onboarding on Android devices.
  static Future<void> maybeShowAfterOnboarding(BuildContext context) async {
    if (kIsWeb || !Platform.isAndroid) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_permissionsPromptSeenKey) == true) return;
    await prefs.setBool(_permissionsPromptSeenKey, true);
    if (!context.mounted) return;
    await showPermissionsSheet(context);
  }

  @override
  State<PermissionsSheet> createState() => _PermissionsSheetState();
}

class _PermissionsSheetState extends State<PermissionsSheet>
    with WidgetsBindingObserver {
  final Map<String, bool> _granted = <String, bool>{};
  bool _loading = true;
  bool _requestingAll = false;
  String? _activeId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_refreshAll());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_refreshAll());
    }
  }

  Future<bool> _checkPermission(String id) async {
    try {
      return switch (id) {
        'default_assistant' => await WakeWordBridge.isDefaultAssistant(),
        'overlay' => await WakeWordBridge.canDrawOverlays(),
        'microphone' => await Permission.microphone.isGranted,
        'notifications' =>
          await Permission.notification.isGranted &&
              await WakeWordBridge.isNotificationListenerEnabled(),
        'contacts' => await Permission.contacts.isGranted,
        'calendar' => await Permission.calendarFullAccess.isGranted,
        'phone' =>
          await Permission.phone.isGranted && await Permission.sms.isGranted,
        'accessibility' => await WakeWordBridge.isAccessibilityEnabled(),
        _ => false,
      };
    } on MissingPluginException {
      return false;
    } on Object {
      return false;
    }
  }

  Future<void> _refreshAll() async {
    final next = <String, bool>{};
    for (final spec in _permissionSpecs) {
      next[spec.id] = await _checkPermission(spec.id);
    }
    if (!mounted) return;
    setState(() {
      _granted
        ..clear()
        ..addAll(next);
      _loading = false;
    });
  }

  Future<void> _requestOne(String id) async {
    if (_activeId != null) return;
    setState(() => _activeId = id);
    try {
      switch (id) {
        case 'default_assistant':
          await WakeWordBridge.openAssistantSettings();
          break;
        case 'overlay':
          await WakeWordBridge.requestOverlayPermission();
          break;
        case 'microphone':
          await _requestRuntime(Permission.microphone);
          break;
        case 'notifications':
          await _requestRuntime(Permission.notification);
          await WakeWordBridge.openNotificationListenerSettings();
          break;
        case 'contacts':
          await _requestRuntime(Permission.contacts);
          break;
        case 'calendar':
          await _requestRuntime(Permission.calendarFullAccess);
          break;
        case 'phone':
          await _requestRuntime(Permission.phone);
          await _requestRuntime(Permission.sms);
          break;
        case 'accessibility':
          await WakeWordBridge.openAccessibilitySettings();
          break;
      }
    } finally {
      await _refreshAll();
      if (mounted) setState(() => _activeId = null);
    }
  }

  Future<void> _requestRuntime(Permission permission) async {
    try {
      final result = await permission.request();
      if (result.isPermanentlyDenied) {
        await openAppSettings();
      }
    } on MissingPluginException {
      // Ignored on non-mobile test/desktop platforms.
    }
  }

  Future<void> _grantRuntimePermissions() async {
    if (_requestingAll) return;
    setState(() => _requestingAll = true);
    try {
      for (final spec in _permissionSpecs) {
        if (spec.isSystemSetting || (_granted[spec.id] ?? false)) continue;
        await _requestOne(spec.id);
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_permissionsPromptSeenKey, true);
    } finally {
      if (mounted) setState(() => _requestingAll = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    watchKrithaPalette(context);
    final total = _permissionSpecs.length;
    final grantedCount = _permissionSpecs
        .where((s) => _granted[s.id] ?? false)
        .length;
    final progress = total == 0 ? 0.0 : grantedCount / total;
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return Container(
      key: const ValueKey('permissions-bottom-sheet'),
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.84,
      ),
      decoration: BoxDecoration(
        color: KrithaColors.bgPrimary,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(KrithaRadius.xl),
        ),
        border: Border(top: BorderSide(color: KrithaColors.borderSubtle)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(height: KrithaSpacing.s10),
          Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: KrithaColors.borderStrong,
              borderRadius: BorderRadius.circular(KrithaRadius.full),
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              KrithaSpacing.s16,
              KrithaSpacing.s14,
              KrithaSpacing.s16,
              KrithaSpacing.s10,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Permissions',
                        style: TextStyle(
                          fontSize: KrithaText.sizeLg,
                          fontWeight: FontWeight.w700,
                          color: KrithaColors.textPrimary,
                        ),
                      ),
                    ),
                    Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: KrithaSpacing.s10,
                        vertical: KrithaSpacing.s4,
                      ),
                      decoration: BoxDecoration(
                        color: KrithaColors.bgSurface,
                        borderRadius: BorderRadius.circular(KrithaRadius.full),
                        border: Border.all(color: KrithaColors.borderSubtle),
                      ),
                      child: Text(
                        '$grantedCount / $total granted',
                        style: TextStyle(
                          fontSize: KrithaText.size2xs,
                          fontWeight: FontWeight.w600,
                          color: KrithaColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: KrithaSpacing.s6),
                Text(
                  'Grant access so Kritha can listen, run device actions, and respond hands-free.',
                  style: TextStyle(
                    fontSize: KrithaText.sizeXs,
                    color: KrithaColors.textMuted,
                  ),
                ),
                SizedBox(height: KrithaSpacing.s10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(KrithaRadius.full),
                  child: LinearProgressIndicator(
                    value: _loading ? null : progress,
                    minHeight: 4,
                    backgroundColor: KrithaColors.bgSurface,
                    color: KrithaColors.accentLightBlue,
                  ),
                ),
              ],
            ),
          ),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: EdgeInsets.fromLTRB(
                KrithaSpacing.s16,
                KrithaSpacing.s4,
                KrithaSpacing.s16,
                KrithaSpacing.s12,
              ),
              itemCount: _permissionSpecs.length,
              separatorBuilder: (_, _) => SizedBox(height: KrithaSpacing.s8),
              itemBuilder: (context, index) {
                final spec = _permissionSpecs[index];
                final isGranted = _granted[spec.id] ?? false;
                final isBusy = _activeId == spec.id;
                return Material(
                  color: KrithaColors.bgSurface,
                  borderRadius: BorderRadius.circular(KrithaRadius.md),
                  child: InkWell(
                    key: ValueKey('permission-row-${spec.id}'),
                    onTap: () => _requestOne(spec.id),
                    borderRadius: BorderRadius.circular(KrithaRadius.md),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: KrithaSpacing.s12,
                        vertical: KrithaSpacing.s10,
                      ),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(KrithaRadius.md),
                        border: Border.all(
                          color: isGranted
                              ? KrithaColors.success.withValues(alpha: 0.35)
                              : KrithaColors.borderSubtle,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: spec.color.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(
                                KrithaRadius.base,
                              ),
                            ),
                            alignment: Alignment.center,
                            child: KrithaIcon(
                              icon: spec.icon,
                              size: KrithaIcons.md,
                              color: isGranted ? KrithaColors.success : spec.color,
                            ),
                          ),
                          SizedBox(width: KrithaSpacing.s12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        spec.title,
                                        style: TextStyle(
                                          fontSize: KrithaText.sizeSm,
                                          fontWeight: FontWeight.w600,
                                          color: KrithaColors.textPrimary,
                                        ),
                                      ),
                                    ),
                                    if (spec.isRequired) ...[
                                      SizedBox(width: KrithaSpacing.s6),
                                      Text(
                                        'Required',
                                        style: TextStyle(
                                          fontSize: KrithaText.size2xs,
                                          fontWeight: FontWeight.w600,
                                          color: KrithaColors.accentLightBlue,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                                SizedBox(height: 2),
                                Text(
                                  spec.description,
                                  style: TextStyle(
                                    fontSize: KrithaText.sizeXs,
                                    color: KrithaColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          SizedBox(width: KrithaSpacing.s8),
                          if (isBusy)
                            const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          else if (isGranted)
                            KrithaIcon(
                              icon: HugeIcons.strokeRoundedCheckmarkCircle02,
                              size: KrithaIcons.md,
                              color: KrithaColors.success,
                            )
                          else
                            Text(
                              spec.isSystemSetting ? 'Open' : 'Allow',
                              style: TextStyle(
                                fontSize: KrithaText.sizeXs,
                                fontWeight: FontWeight.w600,
                                color: KrithaColors.accentLightBlue,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              KrithaSpacing.s16,
              KrithaSpacing.s4,
              KrithaSpacing.s16,
              KrithaSpacing.s14 + bottomInset,
            ),
            child: Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: KrithaColors.textSecondary,
                      side: BorderSide(color: KrithaColors.borderStrong),
                      minimumSize: const Size.fromHeight(44),
                    ),
                    child: const Text('Done'),
                  ),
                ),
                SizedBox(width: KrithaSpacing.s10),
                Expanded(
                  flex: 2,
                  child: FilledButton(
                    onPressed: _requestingAll ? null : _grantRuntimePermissions,
                    style: FilledButton.styleFrom(
                      backgroundColor: KrithaColors.accentBlue,
                      foregroundColor: KrithaColors.textOnAccent,
                      minimumSize: const Size.fromHeight(44),
                    ),
                    child: Text(
                      _requestingAll ? 'Requesting…' : 'Allow Permissions',
                    ),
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
