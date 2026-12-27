import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/room/data/coin_ledger.dart';

typedef Entry = Map<String, dynamic>;

String tr(BuildContext c, String pt, String en) =>
    Localizations.localeOf(c).languageCode == 'pt' ? pt : en;

bool linkable(Habit h) => !h.isArchived && h.kind == HabitKind.positive &&
    !h.hasSubsteps && h.todoLink.isEmpty && !h.needsFocusSession;

class Rewards {
  static const key = 'plusRewardsV1';
  static String get raw => LocalStore.setting(key, '');
  static Rewards load() => Rewards(raw);
  final String source;
  bool enabled = false;
  final items = <Entry>[];
  final goals = <Entry>[];
  final history = <Entry>[];

  Rewards(this.source) {
    if (source.isEmpty) return;
    final data = jsonDecode(source) as Entry;
    enabled = data['enabled'] == true;
    items.addAll((data['items'] as List).cast<Entry>());
    goals.addAll((data['goals'] as List).cast<Entry>());
    history.addAll((data['history'] as List).cast<Entry>());
  }

  Future<bool> save() async {
    if (raw != source) return false;
    await LocalStore.writeSetting(key, jsonEncode({
      'enabled': enabled, 'items': items, 'goals': goals, 'history': history,
    }));
    return true;
  }

  Entry? linked(String id) => items.where((e) => e['habit'] == id).firstOrNull;
  bool unlocked(String id, String day) =>
      history.any((e) => e['habit'] == id && e['day'] == day && e['delta'] < 0);

  int balance(int earned) => math.max(0, earned +
      history.fold<int>(0, (n, e) => n + (e['delta'] as int)));

  bool redeem(Entry item, int earned, DateTime day) {
    final price = item['price'] as int;
    final id = item['habit'] as String;
    if (!enabled || !items.contains(item) || price <= 0 || balance(earned) < price ||
        (id.isNotEmpty && unlocked(id, day.dayKey))) return false;
    history.insert(0, {'name': item['name'], 'delta': -price,
      'day': day.dayKey, 'habit': id});
    return true;
  }

  bool award(Entry goal, int progress) {
    if (!enabled || goal['won'] == true || progress < goal['target']) return false;
    goal['won'] = true;
    history.insert(0, {'name': goal['name'], 'delta': goal['price'],
      'day': AppClock.today().dayKey, 'habit': ''});
    return true;
  }
}

class RewardStats {
  final List<Habit> habits;
  final CoinLedger ledger;
  final int earned;
  RewardStats._(this.habits, this.ledger, this.earned);

  factory RewardStats.read(Rewards book) {
    final habits = LocalStore.readHabits().values.toList();
    final ledger = CoinLedger.of(habits, LocalStore.readFocusSessions(), LocalStore.readTodos());
    final byId = {for (final h in habits) h.id: h};
    var earned = ledger.earned;
    for (final e in book.history) {
      final h = byId[e['habit']];
      if (h != null && !h.tracking && e['delta'] < 0 &&
          h.isCompletedOn(parseDayKey(e['day']))) {
        earned -= CoinLedger.perCheck;
      }
    }
    return RewardStats._(habits, ledger, earned);
  }

  int progress(Entry goal) {
    final h = habits.where((h) => h.id == goal['habit']).firstOrNull;
    return switch (goal['kind']) {
      'focus' => ledger.focusMinutes,
      'tasks' => ledger.todos,
      'perfect' => ledger.perfectDays,
      'streak' => h?.longestStreak ?? 0,
      _ => h?.completions.keys.where((k) => h.isCompletedOn(parseDayKey(k))).length ?? 0,
    };
  }
}

Future<bool> confirmReward(BuildContext c, Entry item, int balance) async {
  final price = item['price'] as int;
  return await showDialog<bool>(
    context: c,
    builder: (d) => AlertDialog(
      title: Text(item['name']),
      content: Text(balance < price
          ? tr(c, 'Saldo insuficiente. Disponível: $balance', 'Insufficient balance: $balance')
          : '${tr(c, "Recompensas", "Rewards")}  $balance → ${balance - price}\n'
            '${tr(c, "Minha Sala permanece igual.", "Room balance stays the same.")}'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d, false),
          child: Text(MaterialLocalizations.of(d).cancelButtonLabel)),
        if (balance >= price)
          FilledButton(onPressed: () => Navigator.pop(d, true),
            child: Text('${tr(c, "Resgatar", "Redeem")} · $price')),
      ],
    ),
  ) ?? false;
}

Future<bool> allowCheck(Habit h, DateTime date, Rewards book) async {
  final item = book.linked(h.id);
  if (item == null || book.unlocked(h.id, date.dayKey)) return true;
  final c = AppNavigator.key.currentState?.overlay?.context;
  if (c == null) return false;
  final earned = RewardStats.read(book).earned;
  if (!await confirmReward(c, item, book.balance(earned))) return false;
  return book.redeem(item, earned, date) && await book.save();
}
