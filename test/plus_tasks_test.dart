import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/todos/data/todo.dart';
import 'package:streak/features/todos/data/todo_groups.dart';
import 'package:streak/features/todos/data/todo_repeat.dart';
import 'package:streak/features/todos/state/todos_controller.dart';

import 'support/app_harness.dart';

void main() {
  useEmptyStore();

  test('old manual sorting falls back to priority', () {
    expect(todoSortOf(3), TodoSort.urgency);
  });

  test('carry forward keeps the date and one task through rollover', () {
    final first = DateTime(2027, 1, 2);
    final next = first.addDays(1);
    final task = testTodo(id: 'a', text: 'Read', due: first).copyWith(carryForward: true);
    final saved = Todo.fromMap(task.toMap());
    expect(saved.due, first);
    expect(groupPending([saved], next).single.group, TodoGroup.today);
    expect(saved.copyWith(done: true, doneAt: next.add(const Duration(hours: 15)))
        .displayDue(next.addDays(1)), next);
  });

  test('cleanup is opt-in, respects age and filtered manual removal', () async {
    final old = DateTime.now().subtract(const Duration(days: 8));
    await LocalStore.writeTodos([
      testTodo(id: 'old', text: 'old', done: true, createdAt: old),
      testTodo(id: 'unknown', text: 'unknown', done: true).copyWith(clearDoneAt: true),
      testTodo(id: 'recent', text: 'recent', done: true),
      testTodo(id: 'open', text: 'open', createdAt: old),
    ]);
    final c = TodosController();
    addTearDown(c.dispose);
    await c.cleanExpired();
    expect(c.all, hasLength(4));
    await c.setRetention(7);
    expect(c.all.map((t) => t.id), unorderedEquals(['unknown', 'recent', 'open']));
    await c.clearCompleted(ids: {'recent', 'open'});
    expect(LocalStore.readTodos().map((t) => t.id), unorderedEquals(['unknown', 'open']));
  });

  test('unlimited repeats stay available today and can skip to tomorrow', () async {
    final today = AppClock.today();
    final task = testTodo(id: 'a', text: 'study', due: today).copyWith(
      repeat: const TodoRepeat(unit: RepeatUnit.days, unlimited: true),
    );
    expect(Todo.fromMap(task.toMap()).repeat, task.repeat);
    await LocalStore.writeTodo(task);
    final c = TodosController();
    addTearDown(c.dispose);
    await c.toggle('a');
    await c.toggle('a');
    expect(c.doneCount, 2);
    expect(c.pendingCount, 1);
    expect(c.byId('a')!.due, today);
    expect(c.byId('a')!.nextTime(today, skipping: true).due, today.addDays(1));
    expect(c.plannedOn(today.addDays(1)), isEmpty);
  });
}
