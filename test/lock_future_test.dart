import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/todos/data/todo_repeat.dart';
import 'package:streak/features/todos/state/todos_controller.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();
  const rule = TodoRepeat(unit: RepeatUnit.days, lockFuture: true);
  final today = AppClock.today();
  final tomorrow = today.addDays(1);
  final task = testTodo(
    id: 'one',
    text: 'Study',
    due: today,
  ).copyWith(repeat: rule);
  test('legacy and roundtrip', () {
    final old = TodoRepeat.fromMap({});
    expect(old.lockFuture, isFalse);
    expect(old.showFuture, isTrue);
    expect(TodoRepeat.fromMap(rule.toMap()), rule);
  });
  for (final fromDone in [false, true]) {
    test(
      'future stays locked and reopens in place, fromDone=$fromDone',
      () async {
        await LocalStore.writeTodo(
          task.copyWith(repeat: rule.copyWith(fromDone: fromDone)),
        );
        final c = TodosController();
        addTearDown(c.dispose);
        expect(c.plannedOn(tomorrow).single.futureLocked, isTrue);
        await c.toggle(task.id);
        c.reload();
        expect(c.byId(task.id)!.futureLocked, isTrue);
        await c.toggle(task.id, fromFocus: true);
        await c.update(c.byId(task.id)!.copyWith(done: true));
        expect(c.history(task.id).length, 1);
        final undo = await c.deleteCompletion(c.history(task.id).single);
        expect(c.all.single.date, today.dayKey);
        await undo();
        expect(c.byId(task.id)!.date, tomorrow.dayKey);
        await c.toggle(c.history(task.id).single.id);
        expect(c.all.single.date, today.dayKey);
        expect(c.plannedOn(tomorrow).single.futureLocked, isTrue);
      },
    );
  }
  test('visibility independent of completion lock', () async {
    await LocalStore.writeTodo(
      task.copyWith(repeat: rule.copyWith(showFuture: false)),
    );
    final c = TodosController();
    addTearDown(c.dispose);
    expect(c.plannedOn(tomorrow), isEmpty);
    await c.toggle(task.id);
    expect(c.plannedOn(tomorrow), isEmpty);
    expect(c.byId(task.id)!.futureLocked, isTrue);
  });
}
