import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/features/settings/pages/profile_editor.dart';
import 'package:streak/features/settings/pages/wallpaper_editor.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();
  testWidgets(
    'profile preview and message update without committing the draft',
    (tester) async {
      await pumpScreen(tester, const ProfileEditor());
      await tester.enterText(
        find.byKey(const ValueKey('profile-bio')),
        'Hello',
      );
      final cover = find.byType(SwitchListTile);
      await tester.ensureVisible(cover);
      await tester.tap(cover);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(cover).value, isTrue);
      expect(LocalStore.setting('plusAvatar', ''), '');
      expect(tester.takeException(), isNull);
    },
  );
  testWidgets('wallpaper preview responds to framing on a phone', (
    tester,
  ) async {
    await tester.runAsync(() async {
      await LocalStore.writeSetting(
        'bgImage',
        File('assets/profile_default.jpg').absolute.path,
      );
    });
    await pumpScreen(tester, const WallpaperEditor());
    final frame = find.byType(ExpansionTile).first;
    await tester.ensureVisible(frame);
    await tester.tap(frame);
    await tester.pumpAndSettle();
    final rotate = find.text('+90°');
    await tester.ensureVisible(rotate);
    await tester.pumpAndSettle();
    await tester.tap(rotate);
    await tester.pumpAndSettle();
    expect(find.text('90°'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
