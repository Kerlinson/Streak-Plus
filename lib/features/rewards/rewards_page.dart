import 'package:streak/features/focus/pages/focus_page.dart';
import 'package:streak/features/habits/widgets/habit_form_basics.dart';
import 'package:streak/core/icons/habit_icons.dart';
import 'package:flutter/material.dart';

import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/features/rewards/rewards.dart';




class RewardsTile extends StatelessWidget {
  const RewardsTile({super.key});
  static final updates = ValueNotifier(0);
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: updates,
    builder: (c, _, child) => SwitchListTile(
      secondary: const Icon(Icons.card_giftcard),
      title: Text(tr(c, 'Gamificação', 'Gamification')),
      subtitle: Text(tr(c, 'Loja e conquistas em Estatísticas', 'Shop and achievements in Statistics')),
      value: Rewards.load().enabled,
      onChanged: (v) async {
        final b = Rewards.load()..enabled = v;
        await b.save();
        updates.value++;
      },
    ),
  );
}

class RewardLinks extends StatelessWidget {
  const RewardLinks({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: RewardsTile.updates,
    builder: (c, _, child) {
      final b = Rewards.load();
      if (!b.enabled) return const SizedBox.shrink();
      final stats = RewardStats.read(b);
      Widget tile(int tab, IconData icon, String title, String number) =>
          Expanded(child: Card(child: InkWell(
            onTap: () async {
              await AppNavigator.push(RewardsPage(initial: tab));
              RewardsTile.updates.value++;
            },
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 12),
              child: Column(children: [
                Icon(icon, color: tab == 0 ? Colors.green : Colors.amber),
                Text(title), Text(number, style: Theme.of(c).textTheme.titleMedium),
              ])),
          )));
      return Row(children: [
        tile(0, Icons.card_giftcard, tr(c,'Recompensas','Rewards'), '${b.balance(stats.earned)}'),
        tile(1, Icons.emoji_events_outlined, tr(c,'Conquistas','Achievements'),
          '${b.goals.where((e) => e["won"] == true).length}/${b.goals.length}'),
      ]);
    },
  );
}

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key, this.initial = 0});
  final int initial;

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  late Rewards book;
  late RewardStats stats;
  int tab = 0;
  String filter = '';
  Future<String?> category() async {
    var name = '';
    var color = Colors.deepPurple.toARGB32();
    final result = await showDialog<String>(context: context, builder: (d) =>
      StatefulBuilder(builder: (_, refresh) => AlertDialog(
        scrollable: true,
        title: Text(t('Nova categoria','New category')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(maxLength: 30, onChanged: (v) => refresh(() => name = v.trim())),
          Wrap(children: [for (final shade in [Colors.deepPurple,Colors.teal,Colors.blue,Colors.pink,Colors.orange])
            IconButton(icon: Icon(color == shade.toARGB32() ? Icons.check_circle : Icons.circle, color: shade),
              onPressed: () => refresh(() => color = shade.toARGB32()))]),
        ]),
        actions: [FilledButton(onPressed: name.isEmpty || book.categories.containsKey(name)
          ? null : () => Navigator.pop(d,name), child: Text(t('Criar','Create')))],
      )));
    if (result != null && mounted) {
      book.categories[result] = color;
      await commit();
    }
    return result;
  }

  bool busy = false;
  String t(String pt, String en) => tr(context, pt, en);
  int get coins => book.balance(stats.earned);

  @override
  void initState() {
    super.initState();
    tab = widget.initial;
    reload();
  }

  void reload() {
    book = Rewards.load();
    stats = RewardStats.read(book);
    var changed = false;
    for (final goal in book.goals) {
      if (book.award(goal, stats.progress(goal))) changed = true;
    }
    if (changed) commit();
  }

  Future<void> commit() async {
    busy = true;
    var ok = false;
    try {
      ok = await book.save();
    } catch (e) {
      debugPrint('Rewards: $e');
    }
    if (!mounted) return;
    busy = false;
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t('Não foi possível salvar. Tente novamente.', 'Could not save. Try again.')),
      ));
    }
    setState(() {
      book = Rewards.load();
      stats = RewardStats.read(book);
    });
  }

  Map<String, String> get kinds => {
    'checks': t('Conclusões de um hábito', 'Habit completions'),
    'streak': t('Melhor sequência', 'Best streak'),
    'tasks': t('Tarefas concluídas', 'Completed tasks'),
    'focus': t('Minutos de foco', 'Focus minutes'),
    'perfect': t('Dias perfeitos', 'Perfect days'),
  };

  Future<void> edit(bool goal, [Entry? old]) async {
    if (busy) return;
    var group = old?['group'] as String? ?? filter;
    var icon = old?['icon'] as String? ?? (goal ? 'trophy' : 'star');
    var minutes = (old?['minutes'] ?? 0).toString();
    var limit = (old?['limit'] ?? 0).toString();
    var period = old?['period'] as String? ?? 'day';
    var stock = old == null || book.stock(old) < 0 ? '' : book.stock(old).toString();
    final held = old != null && book.allowance(old) > 0;
    var name = old?['name'] as String? ?? '';
    var price = old?['price']?.toString() ?? (goal ? '20' : '40');
    var target = old?['target']?.toString() ?? '10';
    var kind = old?['kind'] as String? ?? 'tasks';
    final options = {for (final h in stats.habits)
      if (goal ? !h.isArchived : linkable(h) &&
          (book.linked(h.id) == null || book.linked(h.id) == old)) h.id: h.name};
    var id = old?['habit'] as String? ?? '';
    if (!options.containsKey(id)) id = '';
    final form = GlobalKey<FormState>();
    Widget number(String label, String value, ValueChanged<String> change) =>
        TextFormField(
          decoration: InputDecoration(labelText: label),
          initialValue: value, keyboardType: TextInputType.number,
          maxLength: 6, onChanged: change,
          validator: (v) => (int.tryParse(v ?? '', radix: 10) ?? 0) > 0
              ? null : t('Insira um inteiro positivo', 'Enter a positive integer'),
        );
    final oldIndex = old == null ? -1 : (goal ? book.goals : book.items).indexOf(old);
    final result = await showDialog<Entry>(
      context: context,
      builder: (d) => StatefulBuilder(builder: (_, change) {
        final needs = goal && (kind == 'checks' || kind == 'streak');
        return AlertDialog(
          scrollable: true,
          title: Text(goal ? t('Conquista', 'Achievement') : t('Recompensa', 'Reward')),
          content: SizedBox(width: 340, child: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
            ExpansionTile(
              leading: HabitIcons.isIcon(icon) ? Icon(HabitIcons.resolve(icon)) : Text(icon),
              title: Text(t('Ícone','Icon')),
              children: [IconPicker(selected: icon, color: Theme.of(d).colorScheme.primary,
                onSelected: (v) => change(() => icon = v))],
            ),
            if (!goal) ...[
              Wrap(children: [
                for (final g in book.categories.keys)
                  ChoiceChip(label: Text(g), selected: group == g,
                    onSelected: (v) => change(() => group = v ? g : '')),
                ActionChip(label: Text(t('+ Categoria','+ Category')), onPressed: () async {
                  final g = await category();
                  if (g != null && d.mounted) change(() => group = g);
                }),
              ]),
              TextFormField(initialValue: limit, keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: t('Limite de compras (0 = livre)','Purchase limit (0 = none)')),
                onChanged: (v) => limit = v,
                validator: (v) => (int.tryParse(limit) ?? -1) >= 0 ? null : '≥ 0'),
              DropdownButtonFormField<String>(initialValue: period,
                items: [
                  DropdownMenuItem(value: 'day',child: Text(t('Por dia','Per day'))),
                  DropdownMenuItem(value: 'week',child: Text(t('Por semana','Per week'))),
                  DropdownMenuItem(value: 'month',child: Text(t('Por mês','Per month'))),
                ], onChanged: (v) => period = v!),
              TextFormField(initialValue: stock, keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: t('Estoque (vazio = ilimitado)','Stock (blank = unlimited)')),
                onChanged: (v) => stock = v,
                validator: (v) => stock.isEmpty || (int.tryParse(stock) ?? -1) >= 0 ? null : '≥ 0'),
              TextFormField(initialValue: minutes, enabled: !held, keyboardType: TextInputType.number,
                decoration: InputDecoration(labelText: t('Minutos por passe (0 = sem tempo)','Minutes per pass (0 = untimed)')),
                onChanged: (v) => minutes = v,
                validator: (v) => (int.tryParse(minutes) ?? -1) >= 0 && int.parse(minutes) <= 1440 ? null : '0–1440'),
            ],
            TextFormField(
              initialValue: name, maxLength: 60,
              decoration: InputDecoration(labelText: t('Nome', 'Name')),
              onChanged: (v) => name = v.trim(),
              validator: (v) => (v ?? '').trim().isEmpty ? t('Informe o nome', 'Enter a name') : null,
            ),
            if (goal) ...[
              DropdownButtonFormField<String>(
                initialValue: kind, isExpanded: true,
                decoration: InputDecoration(labelText: t('Condição', 'Condition')),
                items: [for (final k in kinds.entries)
                  DropdownMenuItem(value: k.key, child: Text(k.value))],
                onChanged: (v) => change(() => kind = v!),
              ),
              number(t('Meta', 'Target'), target, (v) => target = v),
            ],
            if (!goal || needs)
              DropdownButtonFormField<String>(
                initialValue: id, isExpanded: true,
                decoration: InputDecoration(labelText: t('Hábito', 'Habit')),
                items: [
                  DropdownMenuItem(value: '', child: Text(needs
                      ? t('Selecionar', 'Select') : t('Sem vínculo', 'No link'))),
                  for (final e in options.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => change(() => id = v!),
                validator: (v) => needs && v == '' ? t('Escolha um hábito', 'Choose a habit') : null,
              ),
            if (!goal) Text(t(
              'Opcional. Vincular exige moedas para marcar o hábito manualmente, uma vez por data. Hábitos positivos simples ou de tempo.',
              'Optional. Linking requires coins for manual check-ins once per date. Simple positive or timed habits.',
            )),
            number(goal ? t('Bônus', 'Bonus') : t('Custo', 'Cost'), price, (v) => price = v),
          ]))),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d),
              child: Text(MaterialLocalizations.of(d).cancelButtonLabel)),
            FilledButton(onPressed: () {
              if (!form.currentState!.validate()) return;
              Navigator.pop(d, <String, dynamic>{
                ...?old, 'icon': icon, 'group': group,
                if (!goal) 'uid': old?['uid'] ?? DateTime.now().microsecondsSinceEpoch.toString(),
                if (!goal) 'limit': int.parse(limit),
                if (!goal) 'period': period,
                if (!goal) 'minutes': int.parse(minutes),
                if (!goal) 'stock': int.tryParse(stock) ?? -1,
                'name': name, 'price': int.parse(price),
                'habit': needs || !goal ? id : '',
                if (goal) 'kind': kind,
                if (goal) 'target': int.parse(target),
              });
            }, child: Text(t('Salvar', 'Save'))),
          ],
        );
      }),
    );
    if (!mounted || result == null) return;
    final list = goal ? book.goals : book.items;
    if (!goal) filter = group;
    if (old == null) {
      list.add(result);
    } else {
      list[oldIndex] = result;
    }
    if (goal) book.award(result, stats.progress(result));
    await commit();
  }

  Future<void> remove(Entry item, bool goal) async {
    if (!goal && book.allowance(item) > 0) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('Use os passes antes de excluir.', 'Use remaining passes first.'))));
      return;
    }
    final yes = await showDialog<bool>(context: context, builder: (d) => AlertDialog(
      title: Text('${t("Excluir", "Delete")} ${item["name"]}?'),
      content: Text(t('O histórico será mantido.', 'History will be kept.')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: Text(MaterialLocalizations.of(d).cancelButtonLabel)),
        FilledButton(onPressed: () => Navigator.pop(d, true), child: Text(t('Excluir', 'Delete'))),
      ],
    ));
    if (!mounted || yes != true) return;
    (goal ? book.goals : book.items).remove(item);
    await commit();
  }

  Future<void> redeem(Entry item) async {
    if (busy || !await confirmReward(context, item, coins) || !mounted) return;
    item.putIfAbsent('minutes', () => 0);
    if (book.redeem(item, stats.earned, AppClock.today())) {
      tab = 3;
      await commit();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('Limite de compras atingido','Purchase limit reached'))));
    }
  }

  Widget card(Entry item, bool goal) {
    final id = item['habit'] as String;
    final h = stats.habits.where((h) => h.id == id).firstOrNull;
    final today = AppClock.today();
    final won = item['won'] == true;
    final progress = goal ? stats.progress(item) : 0;
    final target = goal ? item['target'] as int : 1;
    final unavailable = id.isNotEmpty && (h == null || !linkable(h));
    final credit = book.allowance(item);
    final timed = book.duration(item) > 0;
    final icon = item['icon'] as String? ?? (goal ? 'trophy' : 'star');
    final tint = Color(book.categories[item['group']] ?? 0xff9273ce);
    final done = h?.isCompletedOn(today) ?? false;
    final paid = id.isNotEmpty && book.unlocked(id, today.dayKey);
    return Card(child: Column(children: [
      ListTile(
        leading: CircleAvatar(backgroundColor: tint, child: HabitIcons.isIcon(icon)
            ? Icon(HabitIcons.resolve(icon), color: Colors.white) : Text(icon)),
        title: Text(item['name']),
        subtitle: Text([
          if ((item['group'] ?? '') != '') item['group'] as String,
          if (!goal && tab == 0 && book.stock(item) >= 0) '${t("Estoque","Stock")}: ${book.stock(item)}',
          if (!goal && timed) '${item["minutes"]} min',
          if (tab == 3) timed ? '${(credit / 60).ceil()} min' : '$credit ×',
          if (goal) kinds[item['kind']]!,
          if (id.isNotEmpty) h?.name ?? t('Hábito indisponível', 'Habit unavailable'),
          if (goal) won ? t('Desbloqueada', 'Unlocked') : '$progress / $target',
          '${goal ? "+" : ""}${item["price"]} ${t("moedas", "coins")}',
        ].join(' · ')),
        trailing: PopupMenuButton<String>(
          onSelected: (v) => v == 'edit' ? edit(goal, item) : remove(item, goal),
          itemBuilder: (_) => [
            if (!won) PopupMenuItem(value: 'edit', child: Text(t('Editar', 'Edit'))),
            PopupMenuItem(value: 'delete', child: Text(t('Excluir', 'Delete'))),
          ],
        ),
      ),
      if (goal) Padding(padding: const EdgeInsets.all(12),
        child: LinearProgressIndicator(value: won ? 1.0 : (progress / target).clamp(0.0, 1.0).toDouble())),
      if (!goal) Padding(padding: const EdgeInsets.only(bottom: 10),
        child: FilledButton(
          onPressed: unavailable || (tab == 3 ? (!timed && (paid || done)) : book.stock(item) == 0)
              ? null : () => tab == 3 ? use(item) : redeem(item),
          child: Text(unavailable ? t('Revise o vínculo', 'Review link') :
            tab != 3 ? (book.stock(item) == 0 ? t('Esgotado','Sold out') : t('Comprar','Buy')) :
            (!timed && (paid || done)) ? t('Liberado hoje', 'Unlocked today') : t('Usar','Use')),
        )),
    ]));
  }

  Future<void> use(Entry item) async {
    if (busy) return;
    if (book.duration(item) > 0) {
      await AppNavigator.push(FocusPage(startHabitId: item['habit'] == '' ? 'reward:${item["uid"]}' : item['habit'],
        startMinutes: (book.allowance(item).clamp(1, book.duration(item)) / 60).ceil(),
        startLabel: item['name']));
      if (mounted) setState(reload);
      return;
    }
    final yes = await showDialog<bool>(context: context, builder: (d) => AlertDialog(
      title: Text(item['name']), content: Text(t('Usar sem nova cobrança?', 'Use without paying again?')),
      actions: [
        TextButton(onPressed: () => Navigator.pop(d), child: Text(MaterialLocalizations.of(d).cancelButtonLabel)),
        FilledButton(onPressed: () => Navigator.pop(d,true), child: Text(t('Usar','Use'))),
      ],
    ));
    if (yes != true || !mounted) return;
    await spendPass(book, item, AppClock.today());
    if (mounted) setState(reload);
  }

  @override
  Widget build(BuildContext context) {
    final goal = tab == 1;
    final history = tab == 2;
    final list = goal ? book.goals : book.items.where((item) =>
        (filter.isEmpty || item['group'] == filter) &&
        (tab != 3 || book.allowance(item) > 0)).toList();
    return Scaffold(
      appBar: AppBar(title: Text(goal ? t('Conquistas','Achievements') :
          history ? t('Histórico','History') : t('Recompensas','Rewards')),
        actions: [
          IconButton(icon: Icon(history ? Icons.storefront : Icons.history),
            onPressed: () => setState(() => tab = history ? 0 : 2)),
        ]),
      body: SafeArea(child: AbsorbPointer(absorbing: busy, child: ListView(
        padding: const EdgeInsets.all(16), children: [
          ListTile(leading: const Icon(Icons.stars,color: Colors.green),
            title: Text('$coins ${t("moedas disponíveis","available coins")}')),
          if (!history && !goal) ...[
            SegmentedButton<int>(segments: [
              ButtonSegment(value: 0, label: Text(t('Loja','Shop'))),
              ButtonSegment(value: 3, label: Text(t('Inventário','Inventory'))),
            ], selected: {tab}, onSelectionChanged: (v) => setState(() => tab = v.first)),
            Wrap(spacing: 6, children: [
              for (final g in ['', ...book.categories.keys])
                ChoiceChip(label: Text(g.isEmpty ? t('Todas','All') : g),
                  selected: filter == g, onSelected: (_) => setState(() => filter = g)),
              ActionChip(label: Text(t('+ Categoria','+ Category')), onPressed: category),
            ]),
          ],
          if (!history) ...[
            for (final e in list) card(e, goal),
            if (tab == 3 && list.isEmpty) Text(t('Nenhum passe disponível','No passes available')),
            if (tab != 3) OutlinedButton.icon(onPressed: () => edit(goal), icon: const Icon(Icons.add),
              label: Text(goal ? t('Criar conquista','Create achievement') : t('Criar recompensa','Create reward'))),
          ] else
            for (final e in book.history) ListTile(title: Text(e['name']), subtitle: Text(e['day']),
              trailing: Text(e['seconds'] != null ? '${e["seconds"]} s' :
                e['used'] == true ? t('Usado','Used') : '${e["delta"]}')),
        ],
      ))),
    );
  }
}
