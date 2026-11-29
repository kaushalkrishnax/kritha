import '../canonical_tool_seed_data.dart';
import '../device_tool_executor.dart';
import '../tool_registry.dart';
import 'clock_utility_tools.dart';
import 'communications_media_tools.dart';
import 'device_hardware_tools.dart';
import 'oem_connectors_tools.dart';
import 'workspace_intelligence_tools.dart';

const _abstractToolOverrides = <String>{
  'dismiss_or_delete_alarm',
  'manage_timer',
  'open_settings_page',
};

const _deterministicToolOverrides = <String>{
  'google_play_store',
};

// Registers all built-in deterministic and abstract tools into [registry],
// aligning canonical tiers and wiring real device/utility execution.
void registerBuiltInTools(ToolRegistry registry) {
  for (final tool in [
    ...buildDeviceHardwareTools(),
    ...buildClockUtilityTools(),
    ...buildCommunicationsMediaTools(),
    ...buildOemConnectorTools(),
    ...buildWorkspaceIntelligenceTools(),
  ]) {
    final name = tool.definition.name;
    final meta = canonicalToolSeedMeta[name];
    final tier = _abstractToolOverrides.contains(name)
        ? ToolTier.abstractTool
        : (_deterministicToolOverrides.contains(name)
              ? ToolTier.deterministic
              : tool.tier);

    registry.register(
      tool.copyWith(
        tier: tier,
        displayName: meta?.displayName ?? tool.displayName,
        commonCommands: meta?.commonCommands ?? tool.commonCommands,
        regexPattern: meta?.regexPattern ?? tool.regexPattern,
        priority: meta?.priority ?? tool.priority,
        runningStatus: meta?.runningStatus ?? tool.runningStatus,
        completedStatus: meta?.completedStatus ?? tool.completedStatus,
        execute: (call) async {
          final nativeResult = await DeviceToolExecutor.executeNative(
            name,
            call.arguments,
          );
          if (nativeResult['handled'] == 'dart_fallback') {
            return await tool.execute(call);
          }
          return nativeResult;
        },
      ),
    );
  }
}
