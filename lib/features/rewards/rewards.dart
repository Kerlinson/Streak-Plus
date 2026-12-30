import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:streak/features/habits/widgets/flag_group.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/room/data/coin_ledger.dart';

typedef Entry = Map<String, dynamic>;

String tr(BuildContext c, String pt, String en) =>
    Localizations.localeOf(c).languageCode == 'pt' ? pt : en;

bool linkable(Habit h) => !h.isArchived && (h.kind == HabitKind.positive || h.isTimeAmount) &&
    !h.hasSubsteps && h.todoLink.isEmpty;

class Rewards {
  static const key = 'plusRewardsV1';
  static String get raw => LocalStore.setting(key, '');
  static Rewards load() => Rewards(raw);
  final String source;
  bool enabled = false;
  bool? _achievementsEnabled;
  bool get achievementsEnabled => _achievementsEnabled ?? enabled;
  set achievementsEnabled(bool value) => _achievementsEnabled = value;
  final categories = <String, int>{};
  final items = <Entry>[];
  final goals = <Entry>[];
  final history = <Entry>[];

  Rewards(this.source) {
    if (source.isEmpty) return;
    final data = jsonDecode(source) as Entry;
    categories.addAll(Map<String,int>.from(data['categories'] ?? {}));
    enabled = data['enabled'] == true;
    achievementsEnabled = data['achievementsEnabled'] as bool? ?? enabled;
    items.addAll((data['items'] as List).cast<Entry>());
    goals.addAll((data['goals'] as List).cast<Entry>());
    history.addAll((data['history'] as List).cast<Entry>());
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
    if (!achievementsEnabled || goal['won'] == true || progress < goal['target']) return false;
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

Future<bool> allowCheck(Habit h, DateTime date, Rewards book) async {
  final item = book.linked(h.id);
  if (item == null || book.unlocked(h.id, date.dayKey)) return true;
  if (book.duration(item) > 0) {
    final c = AppNavigator.key.currentState?.overlay?.context;
    if (c == null) return false;
    final n = await rewardFocus(c, h.id, 1);
    if (n == null) return false;
    final current = Rewards.load();
    final pass = current.linked(h.id);
    if (pass == null || current.allowance(pass) == 0) return true;
    return spendPass(current, pass, date);
  }
  if (item.containsKey('minutes') && book.allowance(item) > 0) {
    return spendPass(book, item, date);
  }
  final c = AppNavigator.key.currentState?.overlay?.context;
  if (c == null) return false;
  final earned = RewardStats.read(book).earned;
  if (!await confirmReward(c, item, book.balance(earned))) return false;
  if (!book.redeem(item, earned, date)) return false;
  return spendPass(book, item, date);
}

String rewardTitle(Habit h) {
  if (Rewards.raw.isEmpty) return h.name;
  final b = Rewards.load();
  final e = b.linked(h.id);
  if (!b.enabled || e == null || b.unlocked(h.id, AppClock.today().dayKey)) return h.name;
  return b.allowance(e) > 0 ? '🎟 ${h.name}' : '🔒 ${h.name}';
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

class RewardGate {
  String? id;
  bool enabled = false;
  bool locked = false;
  int price = 40;
  int minutes = 30;
  List<Object> get value => [locked, price, minutes];
  void load(String? key) {
    id = key;
    final b = Rewards.load();
    enabled = b.enabled;
    final e = b.linked(key ?? '---');
    if (e == null) return;
    locked = true;
    price = e['price'];
    minutes = e['minutes'] ?? 0;
  }

  Future<void> persist(String name, String icon, bool supported) async {
    if (!enabled || id == null) return;
    final b = Rewards.load();
    final old = b.linked(id!);
    if (!locked || !supported) {
      if (old == null) return;
      old['habit'] = '';
    } else {
      final e = old ?? <String,dynamic>{'name': name, 'icon': icon, 'habit': id};
      e['price'] = price;
      if (b.allowance(e) == 0) e['minutes'] = minutes;
      if (old == null) b.items.add(e);
    }
    await b.save();
  }

  Widget panel(BuildContext c, VoidCallback refresh, {required Color color}) => FlagGroup(children: [
    HabitFlagToggle(
      icon: LucideIcons.lock,
      title: tr(c, 'Bloquear hábito', 'Lock habit'),
      hint: tr(c, 'Vincular à loja de recompensas', 'Link to the rewards shop'),
      color: color, value: locked,
      onChanged: (v) { locked = v; refresh(); },
    ),
    if (locked) ...[
      ListTile(title: Text(tr(c, 'Custo em moedas', 'Coin cost')),
        trailing: SizedBox(width: 130, child: Row(children: [
          IconButton(onPressed: price > 1 ? () { price--; refresh(); } : null, icon: const Icon(Icons.remove)),
          Expanded(child: FittedBox(fit: BoxFit.scaleDown, child: Text('$price'))),
          IconButton(onPressed: () { price++; refresh(); }, icon: const Icon(Icons.add)),
        ]))),
      ListTile(title: Text(tr(c, 'Tempo por passe', 'Time per pass')),
        trailing: DropdownButton<int>(
          value: minutes, items: [for (final n in {0, 5, 10, 15, 20, 30, 45, 60, minutes})
            DropdownMenuItem(value: n, child: Text(n == 0 ? tr(c, 'Por dia', 'Daily') : '$n min'))],
          onChanged: (v) { minutes = v!; refresh(); },
        )),
    ],
  ]);
}

Future<int?> rewardFocus(BuildContext c, String id, int requested) async {
  if (id.isEmpty || Rewards.raw.isEmpty) return requested;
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
  if (id.isEmpty || Rewards.raw.isEmpty) return;
  final b = Rewards.load();
  final e = id.startsWith('reward:') ? b.items.where((i) => i['uid'] == id.substring(7)).firstOrNull : b.linked(id);
  if (!b.enabled || e == null || b.history.any((row) => row['session'] == session)) return;
  final spent = b.duration(e) == 0 ? 0 : math.min(seconds, b.allowance(e));
  e['credit'] = b.allowance(e) - spent;
  b.history.insert(0, {'name': e['name'], 'delta': 0, 'day': AppClock.today().dayKey,
    'habit': id, 'session': session, 'seconds': spent});
  await b.save();
}
