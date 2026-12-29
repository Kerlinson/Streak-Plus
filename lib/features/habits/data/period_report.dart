import 'dart:math';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/habits/data/habit.dart';

typedef PeriodData = Map<String, dynamic>;

class PeriodReport {
  final DateTime start, end;
  final days = <int, bool>{};
  int done = 0, total = 0, best = 0;
  int get percent => total == 0 ? 0 : done * 100 ~/ total;
  bool meets(int? goal) => goal != null && total > 0 && percent >= goal;
  PeriodReport(Habit h, {DateTime? from, DateTime? until})
    : start = from ?? h.startedAt,
      end = (until ?? h.archivedAt ?? AppClock.today()).atMidnight {
    final groups = <int, List<bool>>{};
    final weekly = h.interval == HabitInterval.weekly;
    final monthly = h.interval == HabitInterval.monthly;
    final flexible = (weekly || monthly) && h.kind != HabitKind.negative;
    final breaks = (h.period['breaks'] as List? ?? const []);
    for (var i = start.epochDay; i <= end.epochDay; i++) {
      final d = epochDayDate(i);
      if (!h.countsOn(d) || breaks.any((b) => i >= b[0] && i < b[1])) continue;
      final hit = h.isCompletedOn(d);
      days[i] = hit;
      final key = !flexible
          ? i
          : weekly
          ? d.startOfWeek(Habit.weekStart).epochDay
          : DateTime(d.year, d.month).epochDay;
      (groups[key] ??= []).add(hit);
    }
    var run = 0;
    for (final row in groups.values) {
      final expected = flexible
          ? min(row.length, max(1, h.targetFrequency))
          : 1;
      final hits = min(expected, row.where((v) => v).length);
      total += expected;
      done += hits;
      run = hits == expected ? run + 1 : 0;
      best = max(run, best);
    }
  }
}
