import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/todos/data/todo_period.dart';
import 'package:streak/features/todos/widgets/task_period_picker.dart';

void main(){
 testWidgets('all and today do not interrupt composing', (tester)async{
  await tester.pumpWidget(const MaterialApp(home:Scaffold(body:Text('test'))));
  final c=tester.element(find.text('test'));
  expect(await pickTaskDate(c,TodoPeriod.all,1),'');
  expect(await pickTaskDate(c,TodoPeriod.today,1),AppClock.today().dayKey);
 });
 for(final period in [TodoPeriod.week,TodoPeriod.month]){
  testWidgets('cancelling the date chooser returns no task for $period',(tester)async{
   await tester.pumpWidget(const MaterialApp(home:Scaffold(body:Text('test'))));
   final c=tester.element(find.text('test'));
   final result=pickTaskDate(c,period,1);
   await tester.pumpAndSettle();
   if(period==TodoPeriod.week)expect(find.byKey(const ValueKey('week-day-1')),findsOneWidget);
   if(period==TodoPeriod.month)expect(find.byType(DatePickerDialog),findsOneWidget);
   Navigator.of(c).pop();
   await tester.pumpAndSettle();
   expect(await result,isNull);
  });
 }
}
