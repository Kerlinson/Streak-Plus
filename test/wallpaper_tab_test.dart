import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/app/app_background.dart';
import 'package:streak/features/settings/data/photo_style.dart';
import 'package:streak/features/settings/widgets/photo_frame.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();
  testWidgets('changing the wallpaper scope preserves child state', (
    tester,
  ) async {
    wallpaperTab.value = 'today';
    addTearDown(() => wallpaperTab.value = 'today');
    await pumpScreen(
      tester,
      const AppBackground(child: Scaffold(body: TextField())),
      settings: {
        'appBackground': 4,
        'bgImage': File('assets/profile_default.jpg').absolute.path,
        'plusWallpaper': const PhotoStyle()
            .set('screen.todos', false)
            .set('cards', 60)
            .encode(),
      },
    );
    expect(find.byType(PhotoFrame), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'draft');
    wallpaperTab.value = 'todos';
    await tester.pumpAndSettle();
    expect(find.byType(PhotoFrame), findsNothing);
    expect(find.text('draft'), findsOneWidget);
  });
}
