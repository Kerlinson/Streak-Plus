import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/habits/data/completion_ops.dart';
import 'package:streak/features/habits/data/habit.dart';

import 'support/app_harness.dart';

void main() {
  final today = AppClock.today();
  final yesterday = today.addDays(-1);
  final limit = testHabit(
    id: 'game',
    name: 'Game',
    kind: HabitKind.quantitative,
    perDayTarget: 180,
  ).copyWith(atMost: true);

  test('explicit zero survives export and counts, missing and future do not', () {
    expect(limit.isCompletedOn(today), isFalse);
    final zero = limit.copyWith(
      completions: CompletionOps.setProgress(limit, today, 0),
    );
    final restored = Habit.fromJson(zero.toJson());
    expect(restored.isCompletedOn(today), isTrue);
    expect(restored.progressOn(today, 0).reachedGoal, isTrue);
    expect(restored.currentStreak, 1);
    expect(CompletionOps.setProgress(limit, today.addDays(1), 0), isEmpty);
    expect(CompletionOps.setProgress(limit.copyWith(atMost: false), today, 0), isEmpty);
    final over = zero.copyWith(completions: CompletionOps.addProgress(zero, today, 181));
    expect(over.isCompletedOn(today), isFalse);
  });

  test('automatic mode only closes elapsed days after opt-in, once', () {
    final auto = limit.copyWith(autoZeroDay: yesterday.epochDay, followCategory: true);
    final closed = Habit.fromJson(auto.toJson()).closeLimitDays(today);
    expect(closed.followCategory, isTrue);
    expect(closed.completions.keys, [yesterday.dayKey]);
    expect(closed.isCompletedOn(yesterday), isTrue);
    expect(closed.isCompletedOn(today), isFalse);
    expect(closed.closeLimitDays(today), same(closed));
    expect(limit.closeLimitDays(today).completions, isEmpty);
    expect(auto.copyWith(archivedAt: yesterday).closeLimitDays(today).completions, isEmpty);
    expect(auto.copyWith(restDays: [yesterday.weekday]).closeLimitDays(today).completions, isEmpty);
  });

  test('catch-up preserves real values, including limits exceeded', () {
    final auto = limit.copyWith(
      autoZeroDay: today.epochDay - 3,
      completions: CompletionOps.setProgress(limit, yesterday, 181),
    );
    final closed = auto.closeLimitDays(today);
    expect(closed.completions.length, 3);
    expect(closed.isCompletedOn(yesterday), isFalse);
    expect(closed.isCompletedOn(today.addDays(-2)), isTrue);
  });
}
