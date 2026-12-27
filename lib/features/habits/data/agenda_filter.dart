import 'package:streak/features/habits/data/day_plan.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/todos/data/todo.dart';

enum AgendaView { day, week, month }
enum AgendaStatus { all, pending, completed }

/// Empty category/group sets mean all. Null types inherit the app preferences.
class AgendaFilter {
  const AgendaFilter({
    this.habits, this.todos, this.categories = const {},
    this.groups = const {}, this.status = AgendaStatus.all,
  });

  final bool? habits;
  final bool? todos;
  final Set<String> categories;
  final Set<String> groups;
  final AgendaStatus status;

  bool get active => habits != null || todos != null ||
      categories.isNotEmpty || groups.isNotEmpty || status != AgendaStatus.all;

  bool _status(bool done) => status == AgendaStatus.all ||
      done == (status == AgendaStatus.completed);

  bool matchesHabit(Habit habit, DateTime day) =>
      habits != false &&
      (categories.isEmpty || categories.contains(habit.category)) &&
      _status(habit.isCompletedOn(day));

  bool matchesTodo(Todo todo) => todos != false &&
      (groups.isEmpty || groups.contains(todo.project) && todo.project.isNotEmpty ||
          todo.tags.any(groups.contains) ||
          (groups.contains('') && todo.project.isEmpty && todo.tags.isEmpty)) &&
      _status(todo.done);

  /// Do not turn hidden appointments into apparently free time.
  DayPlan apply(DayPlan plan, DateTime day) => DayPlan(
    slots: plan.slots.where((slot) {
      if (slot.isGap) return !active;
      if (slot.habit != null) return matchesHabit(slot.habit!, day);
      return matchesTodo(slot.todo!);
    }).toList(),
    anytime: plan.anytime.where((h) => matchesHabit(h, day)).toList(),
  );

  Map<String, dynamic> toMap() => {
    if (habits != null) 'habits': habits,
    if (todos != null) 'todos': todos,
    'categories': categories.toList(), 'groups': groups.toList(),
    'status': status.name,
  };

  factory AgendaFilter.fromMap(Map<String, dynamic> map) {
    Set<String> strings(Object? value) => value is List
        ? value.whereType<String>().toSet() : {};
    return AgendaFilter(
      habits: map['habits'] is bool ? map['habits'] as bool : null,
      todos: map['todos'] is bool ? map['todos'] as bool : null,
      categories: strings(map['categories']), groups: strings(map['groups']),
      status: AgendaStatus.values.where((s) => s.name == map['status']).firstOrNull
          ?? AgendaStatus.all,
    );
  }
}
