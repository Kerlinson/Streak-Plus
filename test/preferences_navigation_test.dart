import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/features/settings/pages/preferences_page.dart';

import 'support/app_harness.dart';

void main() {
  useEmptyStore();

  for (final style in [0, 1, 2]) {
    testWidgets(
      'preferences are grouped, searchable and retain values (style $style)',
      (tester) async {
        await pumpScreen(
          tester,
          const PreferencesPage(),
          settings: {'appStyle': style, 'plusDeleteSeconds': 7},
        );
        expect(find.text('General'), findsOneWidget);
        expect(find.text('Time to undo deletion'), findsNothing);
        final search = find.byKey(const ValueKey('preferences-search'));
        await tester.enterText(search, 'undo deletion');
        await tester.pumpAndSettle();
        expect(find.text('Time to undo deletion'), findsOneWidget);
        await tester.tap(find.text('Time to undo deletion'));
        await tester.pumpAndSettle();
        expect(find.text('Interactions'), findsOneWidget);
        expect(find.text('Time to undo deletion'), findsOneWidget);
        expect(find.text('7 s'), findsOneWidget);
        expect(LocalStore.setting('plusDeleteSeconds', 5), 7);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
