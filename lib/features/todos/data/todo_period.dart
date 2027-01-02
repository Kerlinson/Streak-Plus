import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/todos/data/todo.dart';

enum TodoPeriod { all, today, week, month }

/// Pending overdue tasks stay visible in every period so they are never lost.
bool matchesTodoPeriod(Todo todo, TodoPeriod period, DateTime now, int weekStart) {
  if (period == TodoPeriod.all) return true;
  final today = now.atMidnight;
  final due = todo.displayDue(today)?.atMidnight ?? (todo.done ? todo.doneAt?.atMidnight : null);
  if (due == null) return false;
  if (!todo.done && due.isBefore(today)) return true;
  final start = switch (period) {
    TodoPeriod.today => today,
    TodoPeriod.week => today.startOfWeek(weekStart),
    TodoPeriod.month => DateTime(today.year, today.month),
    TodoPeriod.all => today,
  };
  final end = switch (period) {
    TodoPeriod.today => today.addDays(1),
    TodoPeriod.week => start.addDays(7),
    TodoPeriod.month => DateTime(today.year, today.month + 1),
    TodoPeriod.all => today.addDays(1),
  };
  return !due.isBefore(start) && due.isBefore(end);
}
