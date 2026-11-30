import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kritha/features/intelligence/tools/device_tool_executor.dart';
import 'package:kritha/features/settings/widgets/permissions_sheet.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PermissionsSheet', () {
    testWidgets('renders all permission rows and opens Accessibility and Notification Listener settings', (tester) async {
      final calls = <String>[];
      const wakeChannel = MethodChannel('com.kritha/wake_word');
      const permChannel = MethodChannel('flutter.baseflow.com/permissions/methods');
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        wakeChannel,
        (call) async {
          calls.add(call.method);
          switch (call.method) {
            case 'isDefaultAssistant':
            case 'canDrawOverlays':
            case 'isAccessibilityEnabled':
            case 'isNotificationListenerEnabled':
              return false;
            case 'openAccessibilitySettings':
            case 'openNotificationListenerSettings':
            case 'openAssistantSettings':
            case 'requestOverlayPermission':
              return true;
          }
          return null;
        },
      );
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        permChannel,
        (call) async {
          if (call.method == 'checkPermissionStatus') return 0;
          if (call.method == 'requestPermissions') {
            final args = call.arguments as List<dynamic>? ?? const [];
            return {for (final p in args) p: 0};
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          wakeChannel,
          null,
        );
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          permChannel,
          null,
        );
      });

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: PermissionsSheet()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 100));

      expect(find.byKey(const ValueKey('permission-row-default_assistant')), findsOneWidget);
      expect(find.byKey(const ValueKey('permission-row-microphone')), findsOneWidget);
      expect(find.byKey(const ValueKey('permission-row-notifications')), findsOneWidget);
      expect(find.byKey(const ValueKey('permission-row-overlay')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('permission-row-contacts')),
        120,
      );
      expect(find.byKey(const ValueKey('permission-row-contacts')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('permission-row-calendar')),
        120,
      );
      expect(find.byKey(const ValueKey('permission-row-calendar')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('permission-row-phone')),
        120,
      );
      expect(find.byKey(const ValueKey('permission-row-phone')), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('permission-row-accessibility')),
        120,
      );
      expect(find.byKey(const ValueKey('permission-row-accessibility')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('permission-row-accessibility')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(calls, contains('openAccessibilitySettings'));

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('permission-row-notifications')),
        -120,
      );
      await tester.tap(find.byKey(const ValueKey('permission-row-notifications')));
      await tester.pump(const Duration(milliseconds: 100));
      expect(calls, contains('openNotificationListenerSettings'));
    });
  });

  group('DeviceToolExecutor local tools', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    test('memory_store_recall stores and recalls values', () async {
      final stored = await DeviceToolExecutor.executeNative(
        'memory_store_recall',
        {'action': 'store', 'key': 'wifi_note', 'value': 'Guest network 5G'},
      );
      expect(stored['status'], 'ok');

      final recalled = await DeviceToolExecutor.executeNative(
        'memory_store_recall',
        {'action': 'recall', 'key': 'wifi_note'},
      );
      expect(recalled['status'], 'ok');
      expect(recalled['value'], 'Guest network 5G');
    });

    test('canvas_artifact_editor saves and reads artifacts', () async {
      final saved = await DeviceToolExecutor.executeNative(
        'canvas_artifact_editor',
        {'action': 'create', 'artifact_id': 'notes.md', 'content': '# Hello'},
      );
      expect(saved['status'], 'ok');

      final read = await DeviceToolExecutor.executeNative(
        'canvas_artifact_editor',
        {'action': 'read', 'artifact_id': 'notes.md'},
      );
      expect(read['status'], 'ok');
      expect(read['content'], '# Hello');
    });

    test('scheduled_actions creates and lists actions', () async {
      final created = await DeviceToolExecutor.executeNative(
        'scheduled_actions',
        {'action': 'create', 'title': 'Morning brief', 'schedule': '0 8 * * *'},
      );
      expect(created['status'], 'ok');

      final listed = await DeviceToolExecutor.executeNative(
        'scheduled_actions',
        {'action': 'list'},
      );
      expect(listed['status'], 'ok');
      expect((listed['actions'] as List).length, 1);
    });

    test('code_execution_sandbox evaluates arithmetic expressions', () async {
      final res = await DeviceToolExecutor.executeNative(
        'code_execution_sandbox',
        {'code': '12 * 4'},
      );
      expect(res['status'], 'ok');
      expect(res['stdout'], '48.0');
    });
  });
}
