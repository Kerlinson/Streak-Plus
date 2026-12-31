import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/features/habits/pages/home_page.dart';
import 'package:streak/features/statistics/pages/statistics_page.dart';
import 'support/app_harness.dart';

void main(){
 useEmptyStore();
 testWidgets('manual visibility respects the selected category',(tester)async{
 await seedHabits(tester,[
 testHabit(id:'a',name:'Visible').copyWith(category:'Study'),
 testHabit(id:'d',name:'Other').copyWith(category:'Home'),
 testHabit(id:'b',name:'Category only').copyWith(category:'Study',period:{'hideAvoid':true,'showInCategory':true}),
 testHabit(id:'c',name:'Private item').copyWith(category:'Study',period:{'hideAvoid':true}),
 ]);
 await pumpScreen(tester,const HomePage());
 expect(find.text('Category only'),findsNothing);
 await tester.tap(find.text('Study').first);
 await tester.pumpAndSettle();
 expect(find.text('Category only'),findsOneWidget);
 expect(find.text('Private item'),findsNothing);
 });
 testWidgets('statistics search selects an individual habit',(tester)async{
 await seedHabits(tester,[testHabit(id:'a',name:'Read'),testHabit(id:'b',name:'Listen')]);
 await pumpScreen(tester,const StatisticsPage());
 await tester.tap(find.byIcon(Icons.search).first);
 await tester.pumpAndSettle();
 await tester.enterText(find.byType(TextField),'isten');
 await tester.pumpAndSettle();
 await tester.tap(find.widgetWithText(ListTile,'Listen').last);
 await tester.pumpAndSettle();
 expect(find.byType(TextField),findsNothing);
 });
}
