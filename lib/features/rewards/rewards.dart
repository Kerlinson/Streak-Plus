import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/room/data/coin_ledger.dart';

typedef Entry = Map<String, dynamic>;

String tr(BuildContext c, String pt, String en) =>
    Localizations.localeOf(c).languageCode == 'pt' ? pt : en;

class Rewards {
  static const key = 'plusRewardsV1';
  static String get raw => LocalStore.setting(key, '');
  static Rewards load() => Rewards(raw);
  final String source;
  bool enabled = false;
  // Legacy achievement records are retained for backup and balances only.
  bool get achievementsEnabled => false;
  final categories = <String, int>{};
  final items = <Entry>[];
  final goals = <Entry>[];
  final history = <Entry>[];

  Rewards(this.source) {
    if (source.isEmpty) return;
    final data = jsonDecode(source) as Entry;
    categories.addAll(Map<String,int>.from(data['categories'] ?? {}));
    enabled = data['enabled'] == true;
    items.addAll(((data['items'] as List?) ?? const []).cast<Entry>());
    goals.addAll(((data['goals'] as List?) ?? const []).cast<Entry>());
    history.addAll(((data['history'] as List?) ?? const []).cast<Entry>());
    for (final (i, item) in items.indexed) {
      item['uid'] ??= 'legacy-$i-${item['habit'] ?? ''}';
    }
  }

  Future<bool> save() async {
    if (raw != source) return false;
    await LocalStore.writeSetting(key, jsonEncode({
      'enabled': enabled, 'achievementsEnabled': achievementsEnabled, 'categories': categories, 'items': items, 'goals': goals, 'history': history,
    }));
    return true;
  }

  /// Only undo if nothing has changed since the deletion. Never overwrite
  /// a newer purchase, pass usage, achievement or settings update.
  static Future<bool> undoDeletion(String before, String after) async {
    if (raw != after) return false;
    await LocalStore.writeSetting(key, before);
    return true;
  }

  void removeCategory(String name) {
    categories.remove(name);
    for (final e in [...items, ...goals]) {
      if (e['group'] == name) e['group'] = '';
    }
  }

  void renameCategory(String old, String name, int color) {
    final reordered = {for (final e in categories.entries)
      if (e.key == old) name: color else e.key: e.value};
    categories..clear()..addAll(reordered);
    for (final e in [...items, ...goals]) {
      if (e['group'] == old) e['group'] = name;
    }
  }

  void removeItem(Entry e, {required bool inventory}) {
    if (inventory) {
      e['credit'] = 0;
      if (e['archived'] == true) items.remove(e);
    } else if (allowance(e) > 0) {
      e['archived'] = true;
      e['habit'] = '';
      e['uid'] ??= DateTime.now().microsecondsSinceEpoch.toString();
    } else {
      items.remove(e);
    }
  }

  Entry? linked(String id) => items.where((e) => e['habit'] == id && e['archived'] != true).firstOrNull;
  bool unlocked(String id, String day) =>
      history.any((e) => e['habit'] == id && e['day'] == day && (e['delta'] < 0 || e['used'] == true));

  int balance(int earned) => math.max(0, earned +
      history.fold<int>(0, (n, e) => n + (e['delta'] as int)));

  int allowance(Entry item) => item['credit'] as int? ?? 0;
  int duration(Entry item) => (item['minutes'] as int? ?? 0) * 60;
  int stock(Entry item) => item['stock'] as int? ?? -1;
  bool redeem(Entry item, int earned, DateTime day) {
    final limit = item['limit'] as int? ?? 0;
    if (limit > 0) {
      final start = switch (item['period']) {
        'week' => day.atMidnight.subtract(Duration(days: day.weekday - 1)),
        'month' => DateTime(day.year,day.month),
        _ => day.atMidnight,
      };
      if (history.where((e) => e['purchase'] == item['uid'] && e['delta'] < 0 &&
          !parseDayKey(e['day']).isBefore(start)).length >= limit) return false;
    }
    final price = item['price'] as int;
    final id = item['habit'] as String;
    if (!enabled || item['archived'] == true || !items.contains(item) || price <= 0 || balance(earned) < price ||
        stock(item) == 0 ||
        (!item.containsKey('minutes') && id.isNotEmpty && unlocked(id, day.dayKey))) return false;
    if (stock(item) > 0) item['stock'] = stock(item) - 1;
    if (item.containsKey('minutes')) {
      item['credit'] = allowance(item) + math.max(1, duration(item));
    }
    history.insert(0, {'name': item['name'], 'delta': -price,
      'day': day.dayKey, 'purchase': item['uid'], 'habit': item.containsKey('minutes') ? '' : id});
    return true;
  }

  bool award(Entry goal, int progress) {
    return false;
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
    final excluded = book.history.map((e) => e['session']).whereType<String>().toSet();
    var earned = ledger.earned;
    if (excluded.isNotEmpty) {
      for (final s in LocalStore.readFocusSessions()) {
        if (excluded.contains(s.id)) earned -= s.minutes;
      }
    }
    final charged = <String>{};
    for (final e in book.history) {
      final h = byId[e['habit']];
      if (h != null && !h.tracking &&
          (e['delta'] < 0 || e['used'] == true || e['session'] != null) &&
          charged.add('${h.id}:${e["day"]}') &&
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
            '${tr(c, "O saldo do Meu quarto permanece igual.", "Room balance stays the same.")}'),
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

Future<bool> spendPass(Rewards b, Entry item, DateTime date) {
  if (b.duration(item) > 0) {
    item['credit'] = math.max(0, b.allowance(item) - b.duration(item));
    b.history.insert(0, {'name': item['name'], 'delta': 0, 'day': date.dayKey,
      'habit': item['habit'], 'used': true});
  } else if (item.containsKey('minutes')) {
    item['credit'] = b.allowance(item) - 1;
    b.history.insert(0, {'name': item['name'], 'delta': 0, 'day': date.dayKey,
      'habit': item['habit'], 'used': true});
  }
  return b.save();
}

Future<int?> rewardFocus(BuildContext c, String id, int requested) async {
  if (!id.startsWith('reward:') || Rewards.raw.isEmpty) return requested;
  final b = Rewards.load();
  final e = id.startsWith('reward:') ? b.items.where((i) => i['uid'] == id.substring(7)).firstOrNull : b.linked(id);
  final today = AppClock.today();
  if (!b.enabled || e == null || b.unlocked(id, today.dayKey)) return requested;
  final paid = b.allowance(e) > 0;
  final earned = RewardStats.read(b).earned;
  final balance = b.balance(earned);
  final price = e['price'] as int;
  final seconds = paid ? b.allowance(e) : b.duration(e);
  final timed = b.duration(e) > 0;
  final habit = LocalStore.readHabits()[id];
  final cap = habit != null && habit.isTimeAmount && habit.capsAmount
      ? (habit.goalOn(today) - (habit.completions[today.dayKey]?.count ?? 0)).floor()
      : null;
  final length = math.min((seconds / 60).ceil(), cap ?? 1000000);
  if (cap != null && cap <= 0) {
    ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(tr(c,
        'Limite diário atingido. Seu passe foi mantido.', 'Daily limit reached. Your pass was kept.'))));
    return null;
  }
  final action = await showDialog<int>(context: c, builder: (d) => AlertDialog(
    scrollable: true,
    icon: Icon(paid ? Icons.lock_open : Icons.lock_outline),
    title: Text(e['name']),
    content: Text([
      if (paid) tr(c, 'Passe disponível. Sem nova cobrança.', 'Pass available. No extra charge.')
      else ...[
        tr(c, 'Hábito bloqueado. Quer continuar mesmo assim?', 'Locked habit. Continue anyway?'),
        '${tr(c, "Custo", "Cost")}: $price',
        balance < price ? tr(c, 'Saldo insuficiente', 'Insufficient balance') : '$balance → ${balance-price}',
        if (b.stock(e) == 0) tr(c, 'Esgotado', 'Sold out'),
      ],
      if (timed) '$length min',
      if (cap != null) '${tr(c, "Restante hoje", "Remaining today")}: $cap min',
    ].join('\n')),
    actions: [
      TextButton(onPressed: () => Navigator.pop(d), child: Text(MaterialLocalizations.of(d).cancelButtonLabel)),
      if (!paid) TextButton(onPressed: () => Navigator.pop(d, 0),
        child: Text(tr(c, 'Continuar sem comprar', 'Continue without buying'))),
      FilledButton(onPressed: paid || (balance >= price && b.stock(e) != 0)
          ? () => Navigator.pop(d, 1) : null,
        child: Text(paid ? tr(c, 'Usar e iniciar', 'Use and start') : tr(c, 'Comprar e iniciar', 'Buy and start'))),
    ],
  ));
  if (action == null) return null;
  if (action == 0) return cap == null ? requested : requested <= 0 ? cap : math.min(cap, requested);
  if (!paid && !b.redeem(e, earned, today)) {
    if (c.mounted) ScaffoldMessenger.of(c).showSnackBar(SnackBar(content: Text(tr(c,'Limite atingido','Limit reached'))));
    return null;
  }
  if (!timed) {
    if (!await spendPass(b, e, today)) return null;
    return cap == null ? requested : requested <= 0 ? cap : math.min(cap, requested);
  }
  if (!paid && !await b.save()) return null;
  return requested <= 0 ? length : math.min(length, requested);
}

Future<void> debitFocus(String id, int seconds, String session) async {
  if (!id.startsWith('reward:') || Rewards.raw.isEmpty) return;
  final b = Rewards.load();
  final e = id.startsWith('reward:') ? b.items.where((i) => i['uid'] == id.substring(7)).firstOrNull : b.linked(id);
  if (!b.enabled || e == null || b.history.any((row) => row['session'] == session)) return;
  final spent = b.duration(e) == 0 ? 0 : math.min(seconds, b.allowance(e));
  e['credit'] = b.allowance(e) - spent;
  b.history.insert(0, {'name': e['name'], 'delta': 0, 'day': AppClock.today().dayKey,
    'habit': id, 'session': session, 'seconds': spent});
  await b.save();
}
