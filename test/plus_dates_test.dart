import 'package:flutter_test/flutter_test.dart';
import 'package:streak/features/dates/event.dart';
import 'package:streak/features/todos/data/todo.dart';
import 'package:streak/features/todos/data/todo_repeat.dart';
void main(){
 test('monthly events preserve the original anchor after February',(){
 final e=Event('id','Evento',DateTime(2028,1,31,18),mode:2);
 expect(e.occurs(DateTime(2028,2,29)),isTrue);
 expect(e.display(DateTime(2028,3,1)),DateTime(2028,3,31,18));
 expect(Event.read(e.toMap()).occurrence(2),DateTime(2028,3,31,18));
 });
 test('daily identity is stable, unlimited completions stay separate',(){
 final todo=Todo(id:'id',text:'Task',createdAt:DateTime(2026),date:'29-12-2026',repeat:const TodoRepeat(unit:RepeatUnit.days));
 expect(todo.occurrenceId('one'),todo.occurrenceId('two'));
 final free=todo.copyWith(repeat:const TodoRepeat(unit:RepeatUnit.days,unlimited:true));
 expect(free.occurrenceId('one'),isNot(free.occurrenceId('two')));
 });
}
