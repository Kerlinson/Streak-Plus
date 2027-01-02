import 'package:flutter_test/flutter_test.dart';
import 'package:streak/features/habits/data/agenda_filter.dart';
import 'package:streak/features/habits/data/day_plan.dart';
import 'package:streak/features/settings/data/presentation_preferences.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'package:streak/features/todos/data/todo.dart';
import 'support/app_harness.dart';
import 'package:streak/core/database/local_store.dart';

void main() {
  useEmptyStore();

  test('navigation normalizes duplicates and unknown ids', () {
    expect(PresentationPreferences.normalizeOrder(['stats', 'bad', 'stats']),
      ['stats', 'today', 'todos', 'plan', 'settings']);
    expect(PresentationPreferences.layout('bad'), ItemLayout.automatic);
  });

  test('legacy tab choices do not hide tabs after upgrade', () async {
    await LocalStore.writeSetting('plusHiddenTabs', ['stats']);
    await LocalStore.writeSetting('plusInitialTab', 'stats');
    await LocalStore.writeSetting('plusTabOrder', ['stats', 'today']);
    final settings = SettingsController();
    addTearDown(settings.dispose);
    expect(settings.tabOrder, PresentationPreferences.tabs);
    expect(settings.initialTab, 'today');
    expect(settings.visibleTabs, contains('stats'));
    await settings.setItemLayout(ItemLayout.grid, habits: true);
    await settings.setItemLayout(ItemLayout.compact, habits: false);
    await coldStart();
    final restored = SettingsController();
    addTearDown(restored.dispose);
    expect(restored.habitLayout, ItemLayout.grid);
    expect(restored.todoLayout, ItemLayout.list);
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

