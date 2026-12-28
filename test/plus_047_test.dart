import 'package:flutter/material.dart';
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
    await tester.tapAt(tester.getTopLeft(find.byType(TextFormField)) + const Offset(-24, 14));
    await tester.pump();
    expect(tester.takeException(), isNull);
    expect(focus.tasks.single.done, isFalse);
    expect(find.byType(FocusDoneToggle), findsNothing);
    expect(find.text('Read'), findsOneWidget);
  });
}
