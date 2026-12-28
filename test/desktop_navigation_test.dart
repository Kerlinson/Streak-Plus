import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/utils/responsive.dart';
import 'package:streak/core/widgets/desktop_panes.dart';

void main() {
  testWidgets('desktop keeps list state across split and single pane changes',
      (tester) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);
    const list = Key('list');
    const detail = Key('detail');
    const rail = Key('rail');

    Future<void> show(double width, bool open) async {
      tester.view.physicalSize = Size(width, 900);
      await tester.pumpWidget(MaterialApp(
        home: Builder(
          builder: (context) => DesktopPanes(
            rail: const SizedBox.expand(key: rail),
            list: const SizedBox.expand(key: list),
            detail: const SizedBox.expand(key: detail),
            divider: const VerticalDivider(width: 1),
            split: isWideLayout(context),
            open: open,
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.byKey(rail)).width, 96);
    }

    await show(1920, true);
    final original = tester.element(find.byKey(list));
    expect(tester.getRect(find.byKey(list)).right, 536);
    expect(tester.getSize(find.byKey(detail)).width, 760);
    expect(tester.getCenter(find.byKey(detail)).dx, (537 + 1920) / 2);
    await show(1200, true);
    expect(tester.getRect(find.byKey(detail)).left, 537);
    await show(1199, true);
    expect(find.byKey(list), findsNothing);
    await show(800, true);
    expect(find.byKey(list), findsNothing);
    expect(tester.getSize(find.byKey(detail)).width, 704);
    await show(800, false);
    expect(find.byKey(detail), findsNothing);
    expect(tester.element(find.byKey(list)), same(original));
  }, variant: TargetPlatformVariant.only(TargetPlatform.linux));
}
