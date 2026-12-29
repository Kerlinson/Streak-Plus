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
  final today = AppClock.today();
  final daily = testTodo(id: 'original', text: 'Study', due: today).copyWith(
    steps: const [TodoStep(id: 'a', text: 'Read', done: true),
      TodoStep(id: 'b', text: 'Write')],
    repeat: const TodoRepeat(unit: RepeatUnit.days),
  );

  for (final rule in [
    daily.repeat!,
    const TodoRepeat(unit: RepeatUnit.days, fromDone: true),
    const TodoRepeat(unit: RepeatUnit.days, unlimited: true),
    const TodoRepeat(unit: RepeatUnit.days, spaced: true),
  ]) {
    test('repeat round trip ${rule.toMap()}', () async {
      await LocalStore.writeTodo(daily.copyWith(repeat: rule));
      final controller = TodosController();
      addTearDown(controller.dispose);
      for (var i = 0; i < 3; i++) {
        await controller.toggle(daily.id);
        controller.reload();
        final record = controller.history(daily.id).single;
        expect(record.sourceRepeat, rule);
        await controller.toggle(record.id);
        expect(controller.all.single.id, daily.id);
        expect(controller.all.single.date, today.dayKey);
        expect(controller.all.single.repeat, rule);
        expect(controller.all.single.steps.first.done, isTrue);
        expect(controller.all.single.steps.last.done, isFalse);
        expect(LocalStore.readTodos().length, 1);
      }
    });
  }

  for (final scope in SeriesRemoval.values) {
    test('series removal and undo ${scope.name}', () async {
      final old = daily.doneRecord('history', today, nextDate: daily.date);
      final other = testTodo(id: 'other', text: daily.text, due: today);
      await LocalStore.writeTodos([old, daily, other]);
      final controller = TodosController();
      addTearDown(controller.dispose);
      final undo = await controller.removeSeries([daily], scope);
      expect(controller.byId(other.id), isNotNull);
      expect(controller.byId(daily.id)?.date,
          scope == SeriesRemoval.skip ? today.addDays(1).dayKey : null);
      expect(controller.history(daily.id).length, scope == SeriesRemoval.all ? 0 : 1);
      await undo();
      controller.reload();
      expect(controller.all.length, 3);
      expect(controller.byId(daily.id)?.date, today.dayKey);
      expect(controller.history(daily.id).single.id, old.id);
    });
  }

  test('correcting older history never rewinds the current schedule', () {
    final next = daily.nextTime(today);
    final old = daily.doneRecord('old', today, nextDate: next.date);
    final third = next.nextTime(today);
    final tasks = [third, old, next.doneRecord('recent', today.addDays(1), nextDate: third.date)];
    expect(completionSummary(sortCompleted(tasks)).single.id, 'recent');
    expect(reopenOccurrence(tasks, old), isNull);
    expect(tasks.first, same(third));
    expect(tasks.length, 2);
    expect(Todo.fromMap({'id': 'legacy', 'done': true}).seriesId, isNull);
  });
}
