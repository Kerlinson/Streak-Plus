import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/features/settings/pages/archived_habits_page.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();

  test('emerald default and user link and color choices survive restart', () async {
    final settings = SettingsController();
    expect(settings.accentColor, const Color(0xFF10B981));
    expect(settings.showSupport && settings.showAbout, isTrue);
    await settings.setPlusLinks(support: false);
    await settings.setAccentColor(const Color(0xFF7C3AED));
    settings.dispose();
    await coldStart();
    final saved = SettingsController();
    expect(saved.showSupport, isFalse);
    expect(saved.showAbout, isTrue);
    expect(saved.accentColor, const Color(0xFF7C3AED));
    saved.dispose();
  });

  testWidgets('select all applies to filtered archive and undo restores the batch', (tester) async {
    await seedHabits(tester, [
      for (final name in ['Book A', 'Book B', 'Run'])
        testHabit(id: name, name: name).copyWith(archivedAt: DateTime.now()),
    ]);
    await pumpScreen(tester, const ArchivedHabitsPage());
    await tester.enterText(find.byType(TextField), 'book');
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.checklist));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    expect(find.text('Delete (2)'), findsOneWidget);
    await tester.tap(find.text('Delete (2)'));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(of: find.byType(Dialog), matching: find.text('Delete (2)')));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Book A'), findsNothing);
    await tester.tap(find.byType(SnackBarAction));
    await tester.pumpAndSettle();
    expect(find.text('Book A'), findsOneWidget);
    expect(find.text('Book B'), findsOneWidget);
  });
}
