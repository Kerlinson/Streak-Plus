import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/features/focus/data/focus_session.dart';
import 'package:streak/features/focus/data/session_duration.dart';
import 'package:streak/features/focus/widgets/session_minutes.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();

  test('recent duration uses only this habit and preserves flow time', () {
    FocusSession entry(String id, int day, int target) => FocusSession(
          id: '$id-$day',
          habitId: id,
          targetMinutes: target,
          seconds: 75,
          completed: false,
          startedAt: DateTime(2026, 1, day),
        );
    final history = [entry('b', 5, 10), entry('a', 3, 45), entry('a', 1, 15)];
    expect(recentSessionMinutes(history, 'a'), 45);
    expect(recentSessionMinutes(history, 'c'), isNull);
    expect(recentSessionMinutes([...history, entry('a', 4, 0)], 'a'), 0);
  });

  testWidgets('recent and preset return their own targets, back cancels', (tester) async {
    int? result;
    await pumpScreen(
      tester,
      Scaffold(
        body: Builder(
          builder: (context) => TextButton(
            onPressed: () async {
              result = await Navigator.of(context).push<int>(
                MaterialPageRoute<int>(
                  builder: (_) => const SessionMinutesPage(
                    name: 'Read', preset: 25, recent: 40, initial: 25,
                  ),
                ),
              );
            },
            child: const Text('Open'),
          ),
        ),
      ),
    );
    for (final expected in [40, 25, null]) {
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining('Last ·'));
      await tester.pumpAndSettle();
      if (expected == 25) {
        await tester.tap(find.textContaining('Default ·'));
        await tester.pumpAndSettle();
      }
      await tester.tap(expected == null ? find.byType(BackButton) : find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(result, expected);
    }
  });

  for (final desktop in [false, true]) {
    testWidgets('duration sheet supports direct input and shortcuts (desktop: $desktop)', (tester) async {
      final habit = testHabit(id: 'a', name: 'Read').copyWith(focusMinutes: 25);
      int? result;
      await pumpScreen(
        tester,
        Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () async {
                result = await chooseSessionMinutes(context, habit, 25);
              },
              child: const Text('Open'),
            ),
          ),
        ),
      );
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      tester.view.physicalSize = const Size(390, 844);
      if (desktop) {
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = const Size(1280, 900);
        await tester.pumpAndSettle();
      }
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();
      expect(find.byType(BottomSheet), findsOneWidget);
      expect(find.textContaining('Last ·'), findsNothing);
      await tester.tap(find.descendant(of: find.byType(TextButton), matching: find.text('25 min')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField),'37');
      await tester.pumpAndSettle();
      await tester.tap(find.byIcon(Icons.add));
      await tester.pumpAndSettle();
      expect(tester.widget<TextField>(find.byType(TextField)).controller!.text,'38');
      final chip = find.widgetWithText(ChoiceChip, '45 min');
      await tester.ensureVisible(chip);
      await tester.tap(chip);
      await tester.pumpAndSettle();
      final start = find.byType(FilledButton);
      await tester.ensureVisible(start);
      await tester.tap(start);
      await tester.pumpAndSettle();
      expect(result, 45);
      expect(habit.focusMinutes, 25);
      expect(find.text('Open'), findsOneWidget);
    });
  }
}
