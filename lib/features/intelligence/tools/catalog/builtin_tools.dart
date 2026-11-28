import '../tool_registry.dart';
import 'clock_utility_tools.dart';
import 'communications_media_tools.dart';
import 'device_hardware_tools.dart';
import 'oem_connectors_tools.dart';
import 'workspace_intelligence_tools.dart';

// Registers all built-in deterministic and abstract tools into [registry].
void registerBuiltInTools(ToolRegistry registry) {
  for (final tool in [
    ...buildDeviceHardwareTools(),
    ...buildClockUtilityTools(),
    ...buildCommunicationsMediaTools(),
    ...buildOemConnectorTools(),
    ...buildWorkspaceIntelligenceTools(),
  ]) {
    registry.register(tool);
  }
}
