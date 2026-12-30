import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/collections/library.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/habits/data/completion.dart';
import 'package:streak/features/rewards/milestones.dart';

void main() {
  test(
    'Separate repeated runs, distinct titles and minutes, undo the last log',
    () {
      final e = <String, dynamic>{'state': 0, 'total': 100, 'logs': []};
      void finish(String date) =>
          logSession(e, date: date, minutes: 25, progress: 100, finish: false);
      finish('2026-01-01');
      expect(() => finish('2026-01-01'), throwsStateError);
      restart(e);
      finish('2026-02-02');
      final stats = CollectionStats([e]);
      expect(
        [stats.minutes, stats.distinct, stats.finishes, stats.replays],
        [50, 1, 2, 1],
      );
      expect(CollectionStats([e], since: DateTime(2026, 2)).replays, 1);
      undoLog(e);
      expect(CollectionStats([e]).finishes, 1);
      expect(e['state'], 1);
    },
  );
  test('Open-ended progress never auto finishes', () {
    final e = <String, dynamic>{'state': 0, 'logs': []};
    logSession(e, date: '2026-01-01', minutes: 0, progress: 250, finish: false);
    expect(e['state'], 1);
  });
  test('Repeat daily milestone once per run and preserve best after lapse', () {
    final day = AppClock.today();
    final lapse = day.addDays(-3).dayKey;
    final h = Habit(
      id: 'avoid',
      name: 'Test',
      color: Colors.blue,
      order: 0,
      kind: HabitKind.negative,
      createdAt: day.addDays(-11),
      completions: {lapse: Completion(date: lapse, hour: 9)},
    );
    final m = Milestones(h);
    expect(m.reached[3], hasLength(2));
    expect(m.reached[7], hasLength(1));
    expect(m.current, 3);
    expect(m.best, 8);
  });
}
