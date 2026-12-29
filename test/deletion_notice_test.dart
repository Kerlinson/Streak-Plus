import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/widgets/deletion_notice.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();
  testWidgets('deletion notice shows progress and supports undo', (tester) async {
    var undone = false;
    await pumpScreen(tester, Scaffold(body: Builder(builder: (context) =>
      TextButton(onPressed: () {
        showDeletionNotice(context, title: 'Deleted', detail: 'Study',
          onUndo: () { undone = true; });
      }, child: const Text('Delete')))));
    await tester.tap(find.text('Delete'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 400));
    await tester.pump(const Duration(seconds: 2));
    expect(tester.widget<SnackBar>(find.byType(SnackBar)).duration, const Duration(seconds: 5));
    expect(tester.widget<LinearProgressIndicator>(find.byType(LinearProgressIndicator)).value,
      inExclusiveRange(0.0, 1.0));
    expect(find.text('Study'), findsOneWidget);
    await tester.tap(find.byType(SnackBarAction));
    await tester.pumpAndSettle();
    expect(undone, isTrue);
    expect(deletionNotices.value, 0);
  });
}
