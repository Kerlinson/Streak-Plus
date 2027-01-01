import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/todos/data/todo.dart';
import 'package:streak/features/todos/data/todo_repeat.dart';
import 'package:streak/features/todos/state/todos_controller.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();
  test('future-locked checklists cannot be checked through any controller path', () async {
    final task = testTodo(id: 'a', text: 'Study', due: AppClock.today().addDays(1))
        .copyWith(repeat: const TodoRepeat(unit: RepeatUnit.days, lockFuture: true),
        steps: const [TodoStep(id: 's', text: 'Read')]);
    await LocalStore.writeTodo(task);
    final c = TodosController();
    addTearDown(c.dispose);
    await c.toggleStep('a', 's');
    expect(c.byId('a')!.steps.single.done, isFalse);
    await c.update(task.copyWith(steps: const [
      TodoStep(id: 's', text: 'New title', done: true),
      TodoStep(id: 't', text: 'New step', done: true),
    ]));
    expect(c.byId('a')!.steps.map((s) => s.done), [false, false]);
    expect(c.byId('a')!.steps.first.text, 'New title');
  });

  test('protected completion survives cleanup, except an explicit single deletion', () async {
    await LocalStore.writeSetting('protectCompletedToday', true);
    final now = DateTime.now();
    await LocalStore.writeTodos([
      testTodo(id: 'today', text: 'Today', done: true, createdAt: now),
      testTodo(id: 'old', text: 'Past', done: true,
        createdAt: now.subtract(const Duration(days: 2))),
    ]);
    final c = TodosController();
    addTearDown(c.dispose);
    await c.discard('today');
    expect(c.byId('today'), isNotNull);
    await c.clearCompleted();
    expect(c.all.map((t) => t.id), ['today']);
    await c.discard('today', allowProtected: true);
    expect(c.all, isEmpty);
  });

  test('deleting a completed occurrence does not reopen the recurring task', () async {
    final today = AppClock.today();
    final task = testTodo(id: 'a', text: 'Study', due: today)
        .copyWith(repeat: const TodoRepeat(unit: RepeatUnit.days, lockFuture: true));
    await LocalStore.writeTodo(task);
    final c = TodosController();
    addTearDown(c.dispose);
    await c.toggle('a');
    final record = c.history('a').single;
    await c.discard(record.id);
    expect(c.byId('a')!.due, today.addDays(1));
    expect(c.byId('a')!.futureLocked, isTrue);
    expect(c.plannedDays(today, 3)[today.addDays(1).epochDay], isTrue);
    await c.restore(record);
    expect(c.history('a'), hasLength(1));
  });
}
