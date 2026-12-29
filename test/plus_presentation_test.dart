import 'package:flutter_test/flutter_test.dart';
import 'package:streak/features/habits/data/agenda_filter.dart';
import 'package:streak/features/habits/data/day_plan.dart';
import 'package:streak/features/settings/data/presentation_preferences.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'package:streak/features/todos/data/todo.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();

  test('navigation normalizes duplicates and unknown ids', () {
    expect(PresentationPreferences.normalizeOrder(['stats', 'bad', 'stats']),
      ['stats', 'today', 'todos', 'plan', 'settings', 'dates']);
    expect(PresentationPreferences.layout('bad'), ItemLayout.automatic);
  });

  test('layouts and navigation persist and settings cannot be hidden', () async {
    final settings = SettingsController();
    expect(settings.visibleTabs, isNot(contains('dates')));
    await settings.setTabVisible('dates', true);
    await settings.setTabOrder(['stats', 'today']);
    await settings.setInitialTab('stats');
    await settings.setTabVisible('settings', false);
    await settings.setItemLayout(ItemLayout.grid, habits: true);
    await settings.setItemLayout(ItemLayout.compact, habits: false);
    settings.dispose();
    await coldStart();
    final saved = SettingsController();
    expect(saved.visibleTabs, contains('dates'));
    expect(saved.tabOrder.first, 'stats');
    expect(saved.initialTab, 'stats');
    expect(saved.tabVisible('settings'), isTrue);
    expect(saved.habitLayout, ItemLayout.grid);
    expect(saved.todoLayout, ItemLayout.compact);
    await saved.setTabVisible('stats', false);
    expect(saved.initialTab, isNot('stats'));
    await saved.resetNavigation();
    expect(saved.visibleTabs, isNot(contains('dates')));
    expect(saved.tabOrder, PresentationPreferences.tabs);
    expect(saved.customNavigation, isFalse);
    saved.dispose();
  });

  test('agenda filters combine categories without inventing free time', () {
    final day = DateTime(2026, 8, 12);
    final a = testHabit(id: 'a', name: 'A').copyWith(category: 'study');
    final b = testHabit(id: 'b', name: 'B').copyWith(category: 'home');
    final c = testHabit(id: 'c', name: 'C').copyWith(category: 'other');
    final filter = AgendaFilter.fromMap(const AgendaFilter(
      categories: {'study', 'home'}, status: AgendaStatus.pending,
    ).toMap());
    final plan = DayPlan(slots: [
      DaySlot(start: 0, end: 10, habit: a),
      const DaySlot(start: 10, end: 20),
      DaySlot(start: 20, end: 30, habit: c),
    ], anytime: [b, c]);
    final result = filter.apply(plan, day);
    expect(result.slots.map((s) => s.habit?.id), ['a']);
    expect(result.anytime.map((h) => h.id), ['b']);
    expect(const AgendaFilter().apply(plan, day).slots.length, 3);
  });

  test('task groups and completion status combine independently', () {
    final todo = Todo(id: 'a', text: 'Read', createdAt: DateTime(2026),
      project: 'school', tags: const ['reading'], done: true);
    expect(const AgendaFilter(groups: {'reading'}, status: AgendaStatus.completed)
      .matchesTodo(todo), isTrue);
    expect(const AgendaFilter(groups: {'school'}, status: AgendaStatus.pending)
      .matchesTodo(todo), isFalse);
    expect(const AgendaFilter(groups: {''}).matchesTodo(todo), isFalse);
  });
}

