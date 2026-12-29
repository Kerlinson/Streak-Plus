import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/features/habits/data/completion_ops.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/habits/widgets/habit_heatmap.dart';
import 'package:streak/features/todos/data/todo_period.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();

  test('explicit and automatic zero differ from missing no-goal days', () {
    final today = AppClock.today();
    final yesterday = epochDayDate(today.epochDay - 1);
    final h = testHabit(id: 'zero', name: 'Read',
      kind: HabitKind.quantitative, perDayTarget: 0)
        .copyWith(autoZeroDay: yesterday.epochDay);
    expect(h.isCompletedOn(today), isFalse);
    final manual = h.copyWith(completions: CompletionOps.setProgress(h, today, 0));
    expect(manual.isCompletedOn(today), isTrue);
    expect(h.progressOn(today, 0).reachedGoal,isFalse);
    expect(manual.progressOn(today, 0).reachedGoal,isTrue);
    expect(manual.progressFor(0).reachedGoal,isTrue);
    expect(manual.completions[today.dayKey]!.automaticZero, isFalse);
    final closed = manual.closeLimitDays(today);
    expect(closed.completions[yesterday.dayKey]!.automaticZero, isTrue);
    expect(closed.closeLimitDays(today), same(closed));
  });

  test('daily progress is clamped at the goal, not historical consistency', () {
    final today = AppClock.today();
    final habit = testHabit(id: 'read', name: 'Study',
      kind: HabitKind.quantitative, perDayTarget: 30);
    final partial = habit.copyWith(
      completions: CompletionOps.setProgress(habit, today, 15));
    expect(partial.dailyProgressOn(today), .5);
    final over = habit.copyWith(
      completions: CompletionOps.setProgress(habit, today, 40));
    expect(over.dailyProgressOn(today), 1);
    expect(over.completions[today.dayKey]?.count, 40);
    final cap = habit.copyWith(atMost: true);
    final zero = cap.copyWith(completions: CompletionOps.setProgress(cap, today, 0));
    expect(zero.dailyProgressOn(today), 0);
    expect(zero.isCompletedOn(today), isTrue);
  });

  test('period uses calendar boundaries and preserves overdue pending tasks', () {
    final now = DateTime(2026, 12, 28);
    final past = testTodo(id: 'a', text: 'Overdue', due: DateTime(2026, 12, 15));
    final next = testTodo(id: 'b', text: 'January', due: DateTime(2027, 1, 2));
    final undated = testTodo(id: 'c', text: 'Undated');
    expect(matchesTodoPeriod(past, TodoPeriod.today, now, 1), isTrue);
    expect(matchesTodoPeriod(next, TodoPeriod.week, now, 1), isTrue);
    expect(matchesTodoPeriod(next, TodoPeriod.month, now, 1), isFalse);
    expect(matchesTodoPeriod(undated, TodoPeriod.today, now, 1), isFalse);
    expect(matchesTodoPeriod(undated, TodoPeriod.all, now, 1), isTrue);
  });

  testWidgets('named routes cannot stack and can reopen after closing', (tester) async {
    await pumpScreen(tester, const Scaffold(body: Text('Home')));
    const name = 'focus-test-49';
    AppNavigator.push(const Scaffold(body: Text('First')), name: name);
    AppNavigator.push(const Scaffold(body: Text('Duplicate')), name: name);
    await tester.pumpAndSettle();
    expect(find.text('First'), findsOneWidget);
    expect(find.text('Duplicate'), findsNothing);
    AppNavigator.pop();
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    AppNavigator.push(const Scaffold(body: Text('Reopened')), name: name);
    await tester.pumpAndSettle();
    expect(find.text('Reopened'), findsOneWidget);
    AppNavigator.pop();
    await tester.pumpAndSettle();
  });

  testWidgets('monthly card calendar includes the actual recorded amount', (tester) async {
    final today = AppClock.today();
    final habit = testHabit(id: 'study', name: 'Study',
      kind: HabitKind.quantitative, perDayTarget: 30)
        .copyWith(quantKind: QuantKind.time);
    final logged = habit.copyWith(
      completions: CompletionOps.setProgress(habit, today, 40));
    await pumpScreen(tester, Scaffold(body: SingleChildScrollView(
      // Today cards use the compact, numbered calendar. The other
      // monthly layout is a color-only heatmap.
      child: HabitHeatmap(
        habit: logged, mode: HeatmapMode.month, period: today, compact: true,
      ),
    )));
    expect(find.text(logged.amountText(40)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
