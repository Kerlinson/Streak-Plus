import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/habits/state/habits_controller.dart';
import 'package:streak/features/todos/state/todos_controller.dart';
import 'support/app_harness.dart';

void main(){
 useEmptyStore();
 test('archived avoid habit stops accumulating days',(){
   final end=AppClock.today().addDays(-4);
   final h=Habit(id:'a',name:'Avoid',color:Colors.blue,order:0,
     kind:HabitKind.negative,createdAt:end.addDays(-2),archivedAt:end);
   expect(h.reportDay,end);
   expect(h.isCompletedOn(end),isTrue);
   expect(h.isCompletedOn(end.addDays(1)),isFalse);
   expect(h.cleanDays,3);
   expect(h.currentStreak,3);
 });
 testWidgets('controller rejects changes to archived progress',(tester)async{
   final h=testHabit(id:'archived',name:'Study').copyWith(archivedAt:AppClock.today());
   await seedHabits(tester,[h]);
   await pumpScreen(tester,const Scaffold(body:Text('test')));
   final c=tester.element(find.text('test')).read<HabitsController>();
   await tester.runAsync(()=>c.toggle(h.id,AppClock.today()));
   expect(c.byId(h.id)!.completions,isEmpty);
 });
 testWidgets('trash persists after reload and restores the original task',(tester)async{
   final t=testTodo(id:'trash',text:'Study');
   await seedTodos(tester,[t]);
   await pumpScreen(tester,const Scaffold(body:Text('test')));
   final c=tester.element(find.text('test')).read<TodosController>();
   await tester.runAsync(()async{
     await c.moveToTrash([t]);
     expect(c.byId(t.id),isNull);
     c.reload();
     expect(c.trash.single.single.id,t.id);
     await c.restoreTrash(t.id);
     expect(c.byId(t.id)?.text,t.text);
     expect(c.trash,isEmpty);
   });
 });
}
