import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kritha/features/settings/widgets/personalize_section.dart';
import 'package:kritha/services/memory_store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('MemoryStore', () {
    test('saves, recalls, deletes, and clears memories with revision updates', () async {
      final initialRevision = MemoryStore.revision.value;

      await MemoryStore.save('favorite_color', 'Deep Teal');
      await MemoryStore.save('editor', 'Neovim');
      expect(MemoryStore.revision.value, initialRevision + 2);

      final all = await MemoryStore.loadAll();
      expect(all, {'favorite_color': 'Deep Teal', 'editor': 'Neovim'});

      final exact = await MemoryStore.recall('editor');
      expect(exact.exact, 'Neovim');

      final fuzzy = await MemoryStore.recall('teal');
      expect(fuzzy.exact, isNull);
      expect(fuzzy.matches, {'favorite_color': 'Deep Teal'});

      await MemoryStore.delete('editor');
      expect(await MemoryStore.loadAll(), {'favorite_color': 'Deep Teal'});

      await MemoryStore.clear();
      expect(await MemoryStore.loadAll(), isEmpty);
    });
  });

  group('Settings > Memories UI', () {
    testWidgets('shows saved memories, adds, edits, searches, deletes, and clears', (
      tester,
    ) async {
      await MemoryStore.save('timezone', 'Asia/Kolkata');

      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(body: PersonalizeControl()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Memories'), findsOneWidget);
      expect(find.text('1 saved memory across chats.'), findsOneWidget);

      await tester.tap(find.text('Memories'));
      await tester.pumpAndSettle();

      expect(find.text('timezone'), findsOneWidget);
      expect(find.text('Asia/Kolkata'), findsOneWidget);

      // Add a new memory
      await tester.tap(find.text('Add'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Key *'),
        'drink',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Value *'),
        'Filter coffee',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();

      expect(find.text('drink'), findsOneWidget);
      expect(find.text('Filter coffee'), findsOneWidget);

      // Search memories
      await tester.enterText(
        find.widgetWithText(TextField, 'Search memories…'),
        'coffee',
      );
      await tester.pumpAndSettle();
      expect(find.text('drink'), findsOneWidget);
      expect(find.text('timezone'), findsNothing);

      // Clear search
      await tester.enterText(
        find.widgetWithText(TextField, 'Search memories…'),
        '',
      );
      await tester.pumpAndSettle();

      // Edit existing memory
      await tester.tap(find.text('drink'));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.widgetWithText(TextField, 'Value *'),
        'Black coffee',
      );
      await tester.tap(find.text('Save'));
      await tester.pumpAndSettle();
      expect(find.text('Black coffee'), findsOneWidget);

      // Delete one memory
      await tester.tap(find.byTooltip('Delete memory').first);
      await tester.pumpAndSettle();
      expect((await MemoryStore.loadAll()).length, 1);

      // Clear All
      await tester.tap(find.text('Clear All'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Clear All').last);
      await tester.pumpAndSettle();

      expect(find.text('No memories saved yet'), findsOneWidget);
      expect(await MemoryStore.loadAll(), isEmpty);
    });
  });
}
