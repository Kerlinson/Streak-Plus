import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/features/rewards/rewards.dart';
import 'package:streak/features/room/pages/room_page.dart';
import 'package:streak/features/room/state/room_controller.dart';
import 'package:streak/features/settings/state/settings_controller.dart';

class RewardsTile extends StatelessWidget {
  const RewardsTile({super.key});

  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: const Icon(Icons.card_giftcard),
      title: Text(tr(context, 'Gamificação', 'Gamification')),
      subtitle: Text(tr(context, 'Recompensas e conquistas', 'Rewards and achievements')),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => AppNavigator.push(const RewardsPage()),
    ),
  );
}

class RewardsPage extends StatefulWidget {
  const RewardsPage({super.key});

  @override
  State<RewardsPage> createState() => _RewardsPageState();
}

class _RewardsPageState extends State<RewardsPage> {
  late Rewards book;
  late RewardStats stats;
  int tab = 0;
  bool busy = false;
  String t(String pt, String en) => tr(context, pt, en);
  int get coins => book.balance(stats.earned);

  @override
  void initState() {
    super.initState();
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
    final result = await showDialog<Entry>(
      context: context,
      builder: (d) => StatefulBuilder(builder: (_, change) {
        final needs = goal && (kind == 'checks' || kind == 'streak');
        return AlertDialog(
          scrollable: true,
          title: Text(goal ? t('Conquista', 'Achievement') : t('Recompensa', 'Reward')),
          content: Form(key: form, child: Column(mainAxisSize: MainAxisSize.min, children: [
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
              'Opcional. Vincular exige moedas para marcar o hábito manualmente, uma vez por data. Apenas hábitos positivos simples.',
              'Optional. Linking requires coins for manual check-ins once per date. Simple positive habits only.',
            )),
            number(goal ? t('Bônus', 'Bonus') : t('Custo', 'Cost'), price, (v) => price = v),
          ])),
          actions: [
            TextButton(onPressed: () => Navigator.pop(d),
              child: Text(MaterialLocalizations.of(d).cancelButtonLabel)),
            FilledButton(onPressed: () {
              if (!form.currentState!.validate()) return;
              Navigator.pop(d, <String, dynamic>{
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
    if (old == null) {
      list.add(result);
    } else {
      list[list.indexOf(old)] = result;
    }
    if (goal) book.award(result, stats.progress(result));
    await commit();
  }

  Future<void> remove(Entry item, bool goal) async {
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
    if (book.redeem(item, stats.earned, AppClock.today())) await commit();
  }

  Widget card(Entry item, bool goal) {
    final id = item['habit'] as String;
    final h = stats.habits.where((h) => h.id == id).firstOrNull;
    final today = AppClock.today();
    final won = item['won'] == true;
    final progress = goal ? stats.progress(item) : 0;
    final target = goal ? item['target'] as int : 1;
    final unavailable = id.isNotEmpty && (h == null || !linkable(h));
    final paid = id.isNotEmpty && book.unlocked(id, today.dayKey);
    final done = h?.isCompletedOn(today) ?? false;
    return Card(child: Column(children: [
      ListTile(
        leading: Icon(goal ? Icons.emoji_events_outlined :
          id.isEmpty ? Icons.card_giftcard : Icons.lock_outline),
        title: Text(item['name']),
        subtitle: Text([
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
          onPressed: paid || done || unavailable ? null : () => redeem(item),
          child: Text(unavailable ? t('Revise o vínculo', 'Review link') :
            done ? t('Concluído hoje', 'Done today') :
            paid ? t('Liberado hoje', 'Unlocked today') : t('Resgatar', 'Redeem')),
        )),
    ]));
  }

  @override
  Widget build(BuildContext context) {
    final titles = [t('Recompensas', 'Rewards'), t('Conquistas', 'Achievements'), t('Histórico', 'History')];
    final room = context.watch<SettingsController>().islandEnabled;
    return Scaffold(
      appBar: AppBar(title: Text(t('Gamificação', 'Gamification'))),
      body: SafeArea(child: AbsorbPointer(absorbing: busy, child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (room) Card(child: ListTile(
            leading: const Icon(Icons.home_outlined, color: Colors.amber),
            title: Text(t('Minha Sala', 'My room')),
            trailing: Text('${context.watch<RoomController>().balanceFrom(stats.ledger)}'),
            onTap: () async {
              await AppNavigator.push(const RoomPage());
              if (mounted) setState(reload);
            },
          )),
          SwitchListTile(
            title: Text(t('Recompensas pessoais', 'Personal rewards')),
            subtitle: Text(t('Saldo separado da Minha Sala', 'Separate from your room balance')),
            value: book.enabled,
            onChanged: (v) {
              book.enabled = v;
              if (v) {
                for (final g in book.goals) {
                  book.award(g, stats.progress(g));
                }
              }
              commit();
            },
          ),
          if (book.enabled) ...[
            Card(child: ListTile(
              leading: const Icon(Icons.stars, color: Colors.green),
              title: Text('$coins ${t("moedas disponíveis", "available coins")}'),
              subtitle: Text(t('Calculado pelo histórico de atividades e resgates.',
                  'Based on activity and redemption history.')),
            )),
            Wrap(spacing: 6, children: [
              for (var i = 0; i < titles.length; i++)
                ChoiceChip(label: Text(titles[i]), selected: tab == i,
                  onSelected: (_) => setState(() => tab = i)),
            ]),
            if (tab < 2) ...[
              for (final item in tab == 0 ? book.items : book.goals) card(item, tab == 1),
              OutlinedButton.icon(onPressed: () => edit(tab == 1), icon: const Icon(Icons.add),
                label: Text(tab == 0 ? t('Criar recompensa', 'Create reward') : t('Criar conquista', 'Create achievement'))),
            ] else ...[
              if (book.history.isEmpty) Text(t('Histórico vazio', 'No history yet')),
              for (final entry in book.history) ListTile(
                title: Text(entry['name']), subtitle: Text(entry['day']),
                trailing: Text('${entry["delta"] > 0 ? "+" : ""}${entry["delta"]}'),
              ),
            ],
          ],
        ],
      ))),
    );
  }
}
