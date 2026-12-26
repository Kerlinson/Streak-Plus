import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/habits/data/vacation.dart';
import 'support/app_harness.dart';

void main() {
  final today = AppClock.today();
  final limit = testHabit(id: 'x', name: 'x', kind: HabitKind.quantitative,
      perDayTarget: 60).copyWith(atMost: true, autoZeroDay: today.epochDay);

  test('future pause includes both dates, resumes, and skips automatic zeros', () {
    final start = today.addDays(1);
    final end = today.addDays(3);
    final habit = limit.copyWith(vacations: [VacationPeriod(start: start, end: end)]);
    expect(habit.isOnVacation, isFalse);
    expect(habit.silencesReminder(start), isTrue);
    expect(habit.isPausedOn(end), isTrue);
    expect(habit.isPausedOn(end.addDays(1)), isFalse);
    final closed = habit.closeLimitDays(end.addDays(2));
    expect(closed.completions.keys.toSet(), {today.dayKey, end.addDays(1).dayKey});
  });

  test('open future pause leaves today active and mute preference survives export', () {
    final start = today.addDays(3);
    final habit = limit.copyWith(vacations: [VacationPeriod(start: start, mute: false)]);
    final saved = Habit.fromJson(habit.toJson());
    expect(saved.isOnVacation, isFalse);
    expect(saved.vacations.single.mute, isFalse);
    expect(saved.silencesReminder(start), isFalse);
    expect(VacationPeriod(start: start).silences(start), isTrue);
  });

  test('retroactive single day keeps recorded history', () {
    final day = today.addDays(-2);
    final original = testHabit(id: 'y', name: 'y', done: [day]);
    final paused = original.copyWith(vacations: [VacationPeriod(start: day, end: day)]);
    expect(paused.isCompletedOn(day), isTrue);
    expect(paused.isNeutralOn(day), isFalse);
    expect(paused.isOnVacation, isFalse);
  });
}
