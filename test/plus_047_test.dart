import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:streak/features/habits/widgets/habit_heatmap.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/features/focus/state/focus_controller.dart';
import 'package:streak/features/focus/widgets/focus_task_lists.dart';
import 'package:streak/features/focus/data/focus_alert_preferences.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();

  test('prompt preference is opt-in and survives habit serialization', () {
    final habit = testHabit(id: 'a', name: 'Read');
    expect(habit.askFocusDuration, isFalse);
    final saved = habit.copyWith(askFocusDuration: true).toMap();
    expect(Habit.fromMap(saved).askFocusDuration, isTrue);
  });

  test('break vibration can be disabled independently', () async {
    await const FocusAlertPreferences(vibration: true, breakVibration: false).save();
    final alerts = FocusAlertPreferences.load();
    expect(alerts.vibrates(false), isTrue);
    expect(alerts.vibrates(true), isFalse);
  });

  testWidgets('calendar shows the complete selected month including week six', (tester) async {
    await pumpScreen(tester, Scaffold(body: SingleChildScrollView(child: HabitHeatmap(
      habit: testHabit(id: 'a', name: 'Read'), compact: true,
      mode: HeatmapMode.month, period: DateTime(2026, 8),
    ))), settings: {'weekStart': 1});
    for (var day = 1; day <= 31; day++) {
      expect(find.text('$day'), findsOneWidget);
    }
  });

  testWidgets('unchecking the last completed focus task restores its row', (tester) async {
    final focus = FocusController();
    addTearDown(focus.dispose);
    focus.addTask();
    final id = focus.tasks.single.id;
    focus.setTaskTitle(id, 'Read');
    focus.toggleTask(id);
    await pumpScreen(tester, Scaffold(body: FocusFreeTaskList(focus: focus, maxHeight: 300)));
    await tester.tap(find.byType(FocusDoneToggle));
    await tester.pump();
    await tester.tap(find.byIcon(LucideIcons.check));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(focus.tasks.single.done, isFalse);
    expect(find.byType(FocusDoneToggle), findsNothing);
    expect(find.text('Read'), findsOneWidget);
  });
}
