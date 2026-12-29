import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/features/todos/widgets/todo_check.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();
  testWidgets('a future occurrence explains the lock without toggling', (
    tester,
  ) async {
    var tapped = false;
    await pumpScreen(
      tester,
      Scaffold(
        body: TodoCheck(
          title: 'Study',
          done: false,
          ring: Colors.blue,
          lockedUntil: DateTime(2027, 1, 6),
          onToggle: () => tapped = true,
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.lock_outline));
    await tester.pumpAndSettle();
    expect(tapped, isFalse);
    expect(find.byType(SnackBar), findsOneWidget);
    await tester.pump(const Duration(seconds: 3));
    await tester.pumpAndSettle();
  });
}
