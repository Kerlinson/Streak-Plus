import 'package:streak/features/rewards/rewards_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/features/rewards/rewards.dart';
import 'package:streak/features/todos/widgets/todo_select_bar.dart';

import 'support/app_harness.dart';

void main() {
  useEmptyStore();
  final day = DateTime(2026, 12, 26);

  test('independent reward persists without a habit or a room debit', () async {
    await LocalStore.writeSetting('roomSpent', 17);
    final book = Rewards.load();
    final film = <String, dynamic>{'name': 'Film', 'price': 50, 'habit': ''};
    book.items.add(film);
    expect(book.redeem(film, 120, day), isFalse);
    book.enabled = true;
    expect(book.redeem(film, 120, day), isTrue);
    expect(await book.save(), isTrue);
    await coldStart();
    final restored = Rewards.load();
    expect(restored.balance(120), 70);
    expect(LocalStore.setting('roomSpent', 0), 17);
    expect(restored.redeem(restored.items.single, 65, day), isFalse);
    expect(restored.history, hasLength(1));
  });

  test('one linked redemption per date and no stale overwrite', () async {
    final book = Rewards.load()..enabled = true;
    final item = <String, dynamic>{'name': 'Play', 'price': 40, 'habit': 'a'};
    book.items.add(item);
    final stale = Rewards.load();
    expect(book.redeem(item, 120, day), isTrue);
    expect(book.redeem(item, 120, day), isFalse);
    expect(book.redeem(item, 120, day.add(const Duration(days: 1))), isTrue);
    expect(await book.save(), isTrue);
    expect(await stale.save(), isFalse);
    expect(Rewards.load().balance(120), 40);
  });

  test('achievement bonus only once even after reload', () async {
    final book = Rewards.load()..enabled = true;
    final goal = <String, dynamic>{'name': 'Read', 'target': 3, 'price': 20};
    book.goals.add(goal);
    expect(book.award(goal, 2), isFalse);
    expect(book.award(goal, 3), isTrue);
    await book.save();
    final next = Rewards.load();
    expect(next.award(next.goals.single, 4), isFalse);
    expect(next.balance(0), 20);
  });

  testWidgets('empty selection disables bulk actions but keeps close', (tester) async {
    var closed = false;
    void unexpected() => fail('empty bulk action');
    await pumpScreen(tester, Scaffold(body: TodoSelectBar(
      count: 0, pinned: false, onClose: () => closed = true,
      onPin: unexpected, onEdit: unexpected, onDone: unexpected, onDelete: unexpected,
    )));
    for (final icon in [LucideIcons.pin, LucideIcons.pencil, LucideIcons.checkCheck, LucideIcons.trash2]) {
      await tester.tap(find.byIcon(icon), warnIfMissed: false);
    }
    await tester.tap(find.byIcon(LucideIcons.x));
    expect(closed, isTrue);
  });

  test('timed pass survives restart and charges a saved session once', () async {
    final b = Rewards.load()..enabled = true;
    final item = <String,dynamic>{'name':'Play','habit':'h','uid':'a','price':40,
      'minutes':30,'stock':2,'limit':1,'period':'day'};
    b.items.add(item);
    expect(b.redeem(item,120,day),isTrue);
    expect(b.redeem(item,120,day),isFalse);
    expect(b.stock(item),1);
    await b.save();
    await debitFocus('h',300,'session');
    await debitFocus('h',300,'session');
    await coldStart();
    final saved = Rewards.load();
    expect(saved.allowance(saved.items.single),1500);
    expect(saved.balance(120),80);
    expect(saved.redeem(saved.items.single,120,day.add(const Duration(days:1))),isTrue);
    expect(saved.stock(saved.items.single),0);
  });

  testWidgets('shop and inventory accessible with no habits', (tester) async {
    await pumpScreen(tester, const RewardsPage(), settings: {
      Rewards.key: '{"enabled":true,"items":[],"goals":[],"history":[]}',
    });
    expect(find.text('Create reward'), findsOneWidget);
    await tester.tap(find.text('Create reward'));
    await tester.pumpAndSettle();
    expect(find.text('No link'), findsWidgets);
    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await tester.tap(find.text('Inventory'));
    await tester.pumpAndSettle();
    expect(find.text('No passes available'), findsOneWidget);
  });
}
