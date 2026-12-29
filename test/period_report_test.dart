import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/habits/data/completion.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/habits/data/period_report.dart';

void main() {
  final start = DateTime(2025, 4, 1);
  final habit = Habit(
    id: 'course',
    name: 'Administração',
    color: Colors.blue,
    order: 0,
    createdAt: start,
    archivedAt: start.addDays(19),
    completions: {
      for (var i = 0; i < 18; i++)
        start.addDays(i).dayKey: Completion(date: start.addDays(i).dayKey),
    },
  );
  test('old archives stop on their archive day', () {
    final old = Habit.fromJson(habit.toJson());
    final r = PeriodReport(old);
    expect(r.total, 20);
    expect(r.done, 18);
    expect(r.meets(90), isTrue);
    expect(r.meets(91), isFalse);
    expect(r.best, 18);
  });
  test('moving a deadline keeps later entries and collection', () {
    final changed = habit.copyWith(
      period: {'end': start.epochDay + 3, 'folder': 'Cursos'},
    );
    final saved = Habit.fromJson(changed.toJson());
    expect(saved.completions.length, 18);
    expect(saved.period['folder'], 'Cursos');
    expect(PeriodReport(saved, until: start.addDays(3)).done, 4);
  });
  test('ignore archive gaps and prevent empty awards', () {
    final revised = habit.copyWith(
      period: {
        'breaks': [
          [start.epochDay + 4, start.epochDay + 9],
        ],
      },
    );
    expect(PeriodReport(revised).total, 15);
    expect(
      PeriodReport(
        revised,
        from: start.addDays(4),
        until: start.addDays(8),
      ).meets(1),
      isFalse,
    );
  });
}
