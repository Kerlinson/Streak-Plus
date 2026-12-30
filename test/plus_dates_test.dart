import 'package:flutter_test/flutter_test.dart';
import 'package:streak/features/todos/data/todo.dart';
import 'package:streak/features/todos/data/todo_repeat.dart';
void main(){
 test('daily identity is stable, unlimited completions stay separate',(){
 final todo=Todo(id:'id',text:'Task',createdAt:DateTime(2026),date:'29-12-2026',repeat:const TodoRepeat(unit:RepeatUnit.days));
 expect(todo.occurrenceId('one'),todo.occurrenceId('two'));
 final free=todo.copyWith(repeat:const TodoRepeat(unit:RepeatUnit.days,unlimited:true));
 expect(free.occurrenceId('one'),isNot(free.occurrenceId('two')));
 });
}
