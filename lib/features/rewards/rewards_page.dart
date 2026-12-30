import 'milestones.dart';
import 'package:streak/core/widgets/streak_filter.dart';
import 'package:streak/features/habits/pages/period_widgets.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'package:streak/features/settings/widgets/settings_rows.dart';
import 'package:streak/features/settings/widgets/minimal_settings_widgets.dart';
import 'package:streak/core/express/express_surface.dart';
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

  static Future<void> configure(BuildContext context) async {
    final settings = context.read<SettingsController>();
    final b = Rewards.load();
    var room = settings.islandEnabled;
    var rewards = b.enabled;
    var goals = b.achievementsEnabled;
    final applied = await showModalBottomSheet<bool>(
      context: context, showDragHandle: true, isScrollControlled: true,
      builder: (d) => StatefulBuilder(builder: (_, refresh) => SafeArea(
        child: SingleChildScrollView(padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            Text(tr(d,'Gamificação','Gamification'), style: Theme.of(d).textTheme.titleLarge),
            SwitchListTile(secondary: const Icon(LucideIcons.sofa),
              title: Text(tr(d,'Meu quarto','My room')), value: room,
              onChanged: (v) => refresh(() => room = v)),
            SwitchListTile(secondary: const Icon(LucideIcons.gift),
              title: Text(tr(d,'Recompensas','Rewards')), value: rewards,
              onChanged: (v) => refresh(() => rewards = v)),
            SwitchListTile(secondary: const Icon(LucideIcons.trophy),
              title: Text(tr(d,'Conquistas','Achievements')), value: goals,
              onChanged: (v) => refresh(() => goals = v)),
            TextButton(onPressed: () => refresh(() { room = rewards = goals = false; }),
              child: Text(tr(d,'Desativar tudo','Disable all'))),
            Text(tr(d,'Seus dados serão mantidos.','Your data will be kept.')),
            const SizedBox(height: 16),
            SizedBox(width: double.infinity, child: FilledButton(onPressed: () => Navigator.pop(d,true),
              child: Text(tr(d,'Salvar','Save')))),
          ]),
        ),
      )),
    );
    if (applied != true || !context.mounted) return;
    final latest = Rewards.load()
      ..enabled = rewards
      ..achievementsEnabled = goals;
    if (await latest.save()) {
      await settings.setIslandEnabled(room);
      updates.value++;
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: updates,
    builder: (c, _, child) {
      final room = c.watch<SettingsController>().islandEnabled;
      final b = Rewards.load();
      final count = [room,b.enabled,b.achievementsEnabled].where((e) => e).length;
      final title = tr(c,'Gamificação','Gamification');
      final value = count == 0 ? tr(c,'Desativada','Off') : '$count/3';
      final tap = () => configure(c);
      final settings = c.watch<SettingsController>();
      if (settings.isMinimalStyle) return SoftRow(icon: LucideIcons.sofa,title: title,value: value,onTap: tap);
      if (settings.isExpressStyle) return ExpressTile(icon: LucideIcons.sofa,title: title,value: value,onTap: tap);
      return PickerRow(icon: LucideIcons.sofa,title: title,value: value,onTap: tap);
    },
  );
}

class RewardLinks extends StatelessWidget {
  const RewardLinks({super.key});
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<int>(
    valueListenable: RewardsTile.updates,
    builder: (c, _, child) {
      final b = Rewards.load();
      if (!b.enabled && !b.achievementsEnabled) return const SizedBox.shrink();
      Widget tile(int tab, IconData icon, String title) =>
          Expanded(child: Card(margin: EdgeInsets.zero, child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () async {
              await AppNavigator.push(RewardsPage(initial: tab));
              RewardsTile.updates.value++;
            },
            child: Padding(padding: const EdgeInsets.symmetric(vertical: 16,horizontal: 8),
              child: Column(children: [
                Icon(icon, color: tab == 0 ? Theme.of(c).colorScheme.primary : Colors.amber),
                const SizedBox(height: 8),
                Text(title, textAlign: TextAlign.center, style: Theme.of(c).textTheme.bodyMedium),

              ])),
          )));
      return Padding(padding: const EdgeInsets.only(bottom: 20),child: Row(children: [
        if (b.enabled) tile(0, LucideIcons.gift, tr(c,'Recompensas','Rewards')),
        if (b.enabled && b.achievementsEnabled) const SizedBox(width: 12),
        if (b.achievementsEnabled) tile(1, LucideIcons.trophy, tr(c,'Conquistas','Achievements')),
      ]));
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
  String? filter;
  bool selecting = false;
  final selected = <Entry>{};

  void exitSelection() {
    selecting = false;
    selected.clear();
  }

  void switchTab(int next) => setState(() {
    tab = next;
    exitSelection();
  });

  void toggle(Entry item) => setState(() {
    selecting = true;
    if (!selected.remove(item)) selected.add(item);
  });

  Future<String?> category([String? old]) async {
    var name = old ?? '';
    var color = book.categories[old] ?? Theme.of(context).colorScheme.primary.toARGB32();
    final result = await showDialog<String>(context: context, builder: (d) =>
      StatefulBuilder(builder: (_, refresh) => AlertDialog(
        scrollable: true,
        title: Text(old == null ? t('Nova categoria','New category') : t('Editar categoria','Edit category')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextFormField(initialValue: name,maxLength: 30, onChanged: (v) => refresh(() => name = v.trim())),
          Wrap(children: [for (final shade in [Color(color),Colors.deepPurple,Colors.teal,Colors.blue,Colors.pink,Colors.orange])
            IconButton(icon: Icon(color == shade.toARGB32() ? Icons.check_circle : Icons.circle, color: shade),
              onPressed: () => refresh(() => color = shade.toARGB32()))]),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d),child: Text(MaterialLocalizations.of(d).cancelButtonLabel)),
          FilledButton(onPressed: name.isEmpty || (name != old && book.categories.containsKey(name))
            ? null : () => Navigator.pop(d,name), child: Text(t('Salvar','Save'))),
        ],
      )));
    if (result != null && mounted) {
      if (old == null) {
        book.categories[result] = color;
      } else {
        book.renameCategory(old,result,color);
        if (filter == old) filter = result;
      }
      await commit();
    }
    return result;
  }

  Future<void> manageCategories() async {
    final chosen = <String>{};
    var mode = false;
    await showModalBottomSheet<void>(context: context, showDragHandle: true,
      isScrollControlled: true, builder: (d) => StatefulBuilder(builder: (_, refresh) {
        final names = book.categories.keys.toList();
        chosen.retainAll(names);
        Future<void> delete() async {
          final yes = await confirmDelete(d,chosen.length,
            t('Os itens vão para Sem categoria. Seu inventário será mantido.',
              'Items will move to Uncategorized. Inventory will be kept.'));
          if (!yes || !d.mounted) return;
          final before = book.source;
          for (final name in chosen) {
            book.removeCategory(name);
            if (filter == name) filter = null;
          }
          chosen.clear();
          final saved = await commit();
          if (d.mounted) {
            refresh(() {});
            if (saved) offerUndo(d, before, onRestored: () {
              if (d.mounted) refresh(() {});
            });
          }
        }
        void pick(String name) => refresh(() {
          mode = true;
          if (!chosen.remove(name)) chosen.add(name);
        });
        return SafeArea(child: SizedBox(height: MediaQuery.sizeOf(d).height * .72,
          child: Padding(padding: const EdgeInsets.fromLTRB(16,0,16,16),child: Column(children: [
            Row(children: [
              Expanded(child: Text(t('Categorias','Categories'),style: Theme.of(d).textTheme.titleLarge)),
              IconButton(tooltip: t('Selecionar','Select'),onPressed: () => refresh(() => mode = true),
                icon: const Icon(LucideIcons.listChecks)),
              IconButton(tooltip: t('Nova categoria','New category'),onPressed: () async {
                await category();
                if (d.mounted) refresh(() {});
              }, icon: const Icon(Icons.add)),
            ]),
            if (mode) CheckboxListTile(
              tristate: true, controlAffinity: ListTileControlAffinity.leading,
              title: Text(t('Selecionar tudo','Select all')),
              value: chosen.isEmpty ? false : chosen.length == names.length ? true : null,
              onChanged: (_) => refresh(() {
                if (chosen.length == names.length) { chosen.clear(); }
                else { chosen.addAll(names); }
              })),
            Expanded(child: ReorderableListView(
              buildDefaultDragHandles: false,
              onReorder: (from,to) async {
                if (to > from) to--;
                final moved = names.removeAt(from);
                names.insert(to,moved);
                final colors = Map<String,int>.of(book.categories);
                book.categories..clear()..addEntries(names.map((n) => MapEntry(n,colors[n]!)));
                await commit();
                if (d.mounted) refresh(() {});
              },
              children: [for (var i=0;i<names.length;i++)
                Card(key: ValueKey(names[i]),child: ListTile(
                  leading: CircleAvatar(backgroundColor: Color(book.categories[names[i]]!),radius: 10),
                  title: Text(names[i]),
                  onLongPress: () => pick(names[i]),
                  onTap: () async {
                    if (mode) { pick(names[i]); return; }
                    await category(names[i]);
                    if (d.mounted) refresh(() {});
                  },
                  trailing: mode ? Checkbox(value: chosen.contains(names[i]),onChanged: (_) => pick(names[i]))
                    : ReorderableDragStartListener(index: i,child: const Padding(
                      padding: EdgeInsets.all(8),child: Icon(LucideIcons.gripVertical))),
                )),
              ],
            )),
            if (mode) Row(children: [
              IconButton(tooltip: t('Fechar seleção','Close selection'),onPressed: () => refresh(() {mode=false;chosen.clear();}),
                icon: const Icon(Icons.close)),
              Expanded(child: Text('${chosen.length} ${t("selecionadas","selected")}')),
              IconButton(tooltip: t('Excluir','Delete'),onPressed: chosen.isEmpty ? null : delete,
                color: Theme.of(d).colorScheme.error,icon: const Icon(LucideIcons.trash2)),
            ]),
          ]))));
      }));
  }

  Future<bool> confirmDelete(BuildContext c,int count,String reason) async =>
      await showDialog<bool>(context: c,builder: (d) => AlertDialog(
        title: Text('${t("Excluir","Delete")} $count?'),
        content: Text(reason),
        actions: [
          TextButton(onPressed: () => Navigator.pop(d,false), child: Text(MaterialLocalizations.of(d).cancelButtonLabel)),
          FilledButton(style: FilledButton.styleFrom(backgroundColor: Theme.of(d).colorScheme.error,
              foregroundColor: Theme.of(d).colorScheme.onError),
            onPressed: () => Navigator.pop(d,true),child: Text(t('Excluir','Delete'))),
        ],
      )) ?? false;

  Future<void> removeMany(List<Entry> entries,bool goal) async {
    if (entries.isEmpty) return;
    final inventory = tab == 3;
    final yes = await confirmDelete(context,entries.length,inventory
      ? t('Os passes selecionados serão descartados sem reembolso.','Selected passes will be discarded without refund.')
      : goal ? t('O histórico será mantido.','History will be kept.')
      : t('Itens comprados ficam no inventário. O histórico será mantido.','Purchased passes remain in inventory. History will be kept.'));
    if (!yes || !mounted) return;
    final before = book.source;
    for (final e in entries) {
      if (goal) { book.goals.remove(e); }
      else { book.removeItem(e,inventory: inventory); }
    }
    selected.clear();
    if (await commit() && mounted) offerUndo(context, before);
  }

  void offerUndo(BuildContext c, String before, {VoidCallback? onRestored}) {
    final after = book.source;
    final messenger = ScaffoldMessenger.of(c);
    final labels = c.l10n;
    messenger.showSnackBar(SnackBar(
      content: Text(labels.plus_item_deleted),
      duration: const Duration(seconds: 8),
      action: SnackBarAction(label: labels.undo, onPressed: () async {
        final restored = await Rewards.undoDeletion(before, after);
        if (!mounted) return;
        if (restored) {
          setState(reload);
          onRestored?.call();
        } else {
          messenger.showSnackBar(SnackBar(content: Text(labels.plus_undo_conflict)));
        }
      }),
    ));
  }

  Future<void> moveMany() async {
    final group = await showDialog<String>(context: context,builder: (d) => SimpleDialog(
      title: Text(t('Mover para categoria','Move to category')),
      children: [for (final name in ['',...book.categories.keys])
        SimpleDialogOption(onPressed: () => Navigator.pop(d,name),
          child: Text(name.isEmpty ? t('Sem categoria','Uncategorized') : name))],
    ));
    if (group == null || !mounted) return;
    for (final e in selected) { e['group'] = group; }
    selected.clear();
    await commit();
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

  Future<bool> commit() async {
    busy = true;
    var ok = false;
    try {
      ok = await book.save();
    } catch (e) {
      debugPrint('Rewards: $e');
    }
    if (!mounted) return ok;
    busy = false;
    selected.clear();
    if (!ok) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(t('Não foi possível salvar. Tente novamente.', 'Could not save. Try again.')),
      ));
    }
    setState(() {
      book = Rewards.load();
      stats = RewardStats.read(book);
    });
    return ok;
  }

  Map<String, String> get kinds => {
    'checks': t('Conclusões de um hábito', 'Habit completions'),
    'streak': t('Melhor sequência', 'Best streak'),
    'tasks': t('Tarefas concluídas', 'Completed tasks'),
    'focus': t('Minutos de foco', 'Focus minutes'),
    'perfect': t('Dias perfeitos', 'Perfect days'),
  };

  bool routeActive(BuildContext c)=>ModalRoute.of(c)?.isCurrent==true;
  bool _editing=false;
  Future<void> edit(bool goal,[Entry? old]) async {
    if(_editing||busy)return;
    _editing=true;
    try{await _editEntry(goal,old);}finally{_editing=false;}
  }
  Future<void> _editEntry(bool goal,Entry? old) async {
    if (busy) return;
    var group = old?['group'] as String? ?? filter ?? '';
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
    final reduced=MediaQuery.disableAnimationsOf(context);
    final route=PageRouteBuilder<Entry>(
      fullscreenDialog:true,opaque:true,
      transitionDuration:Duration(milliseconds:reduced?0:180),
      reverseTransitionDuration:Duration(milliseconds:reduced?0:150),
      transitionsBuilder:(context,animation,_,child)=>SlideTransition(
        position:Tween<Offset>(begin:const Offset(1,0),end:Offset.zero).chain(CurveTween(curve:Curves.easeOutCubic)).animate(animation),child:child),
      pageBuilder: (d,_,_) => StatefulBuilder(builder: (_, change) {
        final needs = goal && (kind == 'checks' || kind == 'streak');
        return Scaffold(
          backgroundColor:Theme.of(d).colorScheme.surface,
          appBar: AppBar(
            leading: IconButton(icon: const Icon(Icons.close), onPressed: () => Navigator.pop(d)),
            title: Text(goal
              ? (old == null ? t('Nova conquista', 'New achievement') : t('Editar conquista', 'Edit achievement'))
              : (old == null ? t('Nova recompensa', 'New reward') : t('Editar recompensa', 'Edit reward'))),
            actions: [Padding(padding: const EdgeInsets.only(right: 12), child:
              FilledButton(onPressed: () {
              if (!routeActive(d) || !form.currentState!.validate()) return;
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
            }, child: Text(t('Salvar', 'Save'))))],
          ),
          body: SafeArea(child: Form(key: form,
            child: SingleChildScrollView(padding: const EdgeInsets.all(16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            TextFormField(
              initialValue: name, maxLength: 60,
              decoration: InputDecoration(labelText: t('Nome', 'Name')),
              onChanged: (v) => name = v.trim(),
              validator: (v) => (v ?? '').trim().isEmpty ? t('Informe o nome', 'Enter a name') : null,
            ),
            const SizedBox(height: 12),
            ExpansionTile(
              leading: HabitIcons.isIcon(icon) ? Icon(HabitIcons.resolve(icon)) : Text(icon),
              title: Text(t('Ícone','Icon')),
              children: [IconPicker(selected: icon, color: Theme.of(d).colorScheme.primary,
                onSelected: (v) => change(() => icon = v))],
            ),
            Wrap(children: [
                for (final g in book.categories.keys)
                  StreakFilter(label: Text(g), selected: group == g,
                    onSelected: (v) => change(() => group = v ? g : '')),
                ActionChip(label: Text(t('+ Categoria','+ Category')), onPressed: () async {
                  final g = await category();
                  if (g != null && d.mounted) change(() => group = g);
                }),
              ]),
            if (!goal) ...[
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
          ])))),
        );
      }));
    final result=await Navigator.of(context).push<Entry>(route);
    await route.completed;
    if (!mounted || result == null) return;
    final list = goal ? book.goals : book.items;
    filter = group.isEmpty ? null : group;
    if (old == null) {
      list.add(result);
    } else {
      list[oldIndex] = result;
    }
    if (goal) book.award(result, stats.progress(result));
    await commit();
  }

  Future<void> remove(Entry item, bool goal) => removeMany([item],goal);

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
    final tint = Color(book.categories[item['group']] ?? Theme.of(context).colorScheme.primary.toARGB32());
    final done = h?.isCompletedOn(today) ?? false;
    final paid = id.isNotEmpty && book.unlocked(id, today.dayKey);
    return Padding(padding: const EdgeInsets.only(bottom: 10),
      child: Card(margin: EdgeInsets.zero,child: Column(children: [
      ListTile(
        selected: selecting && selected.contains(item),
        onTap: selecting ? () => toggle(item) : null,
        onLongPress: () => toggle(item),
        leading: CircleAvatar(backgroundColor: tint, child: HabitIcons.isIcon(icon)
            ? Icon(HabitIcons.resolve(icon), color: Colors.white) : Text(icon)),
        title: Text(item['name']),
        subtitle: Text([
          if ((item['group'] ?? '') != '') item['group'] as String,
          if (!goal && tab == 0 && book.stock(item) >= 0) '${t("Estoque","Stock")}: ${book.stock(item)}',
          if (!goal && timed) '${item["minutes"]} min',
          if (tab == 3) timed ? '${(credit / 60).ceil()} min' : '$credit ×',
          if (goal) kinds[item['kind']] ?? t('Conclusões','Completions'),
          if (id.isNotEmpty) h?.name ?? t('Hábito indisponível', 'Habit unavailable'),
          if (goal) won ? t('Desbloqueada', 'Unlocked') : '$progress / $target',
          '${goal ? "+" : ""}${item["price"]} ${t("moedas", "coins")}',
        ].join(' · ')),
        trailing: selecting ? Checkbox(value: selected.contains(item),onChanged: (_) => toggle(item)) : PopupMenuButton<String>(
          onSelected: (v) async {
            if (v == 'edit') { await edit(goal,item); }
            else if (v == 'delete') { await remove(item,goal); }
            else {
              final list = goal ? book.goals : book.items;
              final i = list.indexOf(item);
              if (i >= 0) {
                final next = i + (v == 'up' ? -1 : 1);
                if (next >= 0 && next < list.length) {
                  list.removeAt(i);
                  list.insert(next,item);
                  await commit();
                }
              }
            }
          },
          itemBuilder: (_) => [
            if (!won && tab != 3) PopupMenuItem(value: 'edit', child: Text(t('Editar', 'Edit'))),
            if (tab != 3) PopupMenuItem(value: 'up',child: Text(t('Mover para cima','Move up'))),
            if (tab != 3) PopupMenuItem(value: 'down',child: Text(t('Mover para baixo','Move down'))),
            PopupMenuItem(value: 'delete', child: Text(t('Excluir', 'Delete'))),
          ],
        ),
      ),
      if (goal) Padding(padding: const EdgeInsets.all(12),
        child: LinearProgressIndicator(value: won ? 1.0 : (progress / target).clamp(0.0, 1.0).toDouble())),
      if (!goal && !selecting) Padding(padding: const EdgeInsets.only(bottom: 10),
        child: FilledButton(
          onPressed: unavailable || (tab == 3 ? (!timed && (paid || done)) : book.stock(item) == 0)
              ? null : () => tab == 3 ? use(item) : redeem(item),
          child: Text(unavailable ? t('Revise o vínculo', 'Review link') :
            tab != 3 ? (book.stock(item) == 0 ? t('Esgotado','Sold out') : t('Comprar','Buy')) :
            (!timed && (paid || done)) ? t('Liberado hoje', 'Unlocked today') : t('Usar','Use')),
        )),
    ])));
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
    final list = (goal ? book.goals : book.items).where((item) =>
        (filter == null || (item['group'] ?? '') == filter) &&
        (goal || (tab == 3 ? book.allowance(item) > 0 : item['archived'] != true))).toList();
    selected.retainAll(list);
    return PopScope(canPop: !selecting,onPopInvokedWithResult: (didPop,_) {
      if (!didPop && selecting) setState(exitSelection);
    },child: Scaffold(
      appBar: AppBar(title: Text(goal ? t('Conquistas','Achievements') :
          history ? t('Histórico','History') : t('Recompensas','Rewards')),
        actions: [
          if (!history) IconButton(tooltip: t('Selecionar','Select'),
            icon: const Icon(LucideIcons.listChecks),onPressed: () => setState(() => selecting = true)),
          IconButton(icon: Icon(history ? Icons.storefront : Icons.history),
            onPressed: () => switchTab(history ? widget.initial : 2)),
        ]),
      bottomNavigationBar: !history && selecting ? SafeArea(child: Padding(
        padding: const EdgeInsets.all(12),child: Card(margin: EdgeInsets.zero,child: Row(children: [
          IconButton(tooltip: t('Fechar seleção','Close selection'),onPressed: () => setState(exitSelection),icon: const Icon(Icons.close)),
          Expanded(child: Text('${selected.length} ${t("selecionados","selected")}')),
          IconButton(tooltip: t('Mover','Move'),onPressed: selected.isEmpty || busy ? null : moveMany,icon: const Icon(LucideIcons.folder)),
          IconButton(tooltip: t('Excluir','Delete'),onPressed: selected.isEmpty || busy ? null : () => removeMany(selected.toList(),goal),
            color: Theme.of(context).colorScheme.error,icon: const Icon(LucideIcons.trash2)),
        ])))) : null,
      body: SafeArea(child: AbsorbPointer(absorbing: busy, child: ListView(
        padding: const EdgeInsets.all(16), children: [
          if(goal && !history) const PeriodLink(awards:true),
          if(goal && !history) MilestoneLink(stats.habits),
          if (!goal && !history) ListTile(leading: Icon(Icons.stars,color: Theme.of(context).colorScheme.primary),
            title: Text('$coins ${t("moedas disponíveis","available coins")}')),
          if (!history) ...[
            if (!goal) SegmentedButton<int>(segments: [
              ButtonSegment(value: 0, label: Text(t('Loja','Shop'))),
              ButtonSegment(value: 3, label: Text(t('Inventário','Inventory'))),
            ], selected: {tab}, onSelectionChanged: (v) => switchTab(v.first)),
            const SizedBox(height: 12),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final g in <String?>[null, ...book.categories.keys, if (book.categories.isNotEmpty) ''])
                StreakFilter(label: Text(g == null ? t('Todas','All') : g.isEmpty ? t('Sem categoria','Uncategorized') : g),
                  selected: filter == g, onSelected: (_) => setState(() {filter = g; selected.clear();})),
              StreakFilter(avatar: const Icon(LucideIcons.slidersHorizontal,size: 16),label: Text(t('Categorias','Categories')),selected:false,onSelected:(_)=>manageCategories()),
            ]),
          ],
          if (!history) ...[
            const SizedBox(height: 16),
            if (selecting) CheckboxListTile(
              tristate: true,controlAffinity: ListTileControlAffinity.leading,
              title: Text(t('Selecionar tudo','Select all')),
              value: selected.isEmpty ? false : selected.length == list.length ? true : null,
              onChanged: list.isEmpty ? null : (_) => setState(() {
                if (selected.length == list.length) { selected.clear(); }
                else { selected.addAll(list); }
              })),
            for (final e in list) card(e, goal),
            if (tab == 3 && list.isEmpty) Text(t('Nenhum passe disponível','No passes available')),
            if (!selecting && tab != 3) OutlinedButton.icon(onPressed: () => edit(goal), icon: const Icon(Icons.add),
              label: Text(goal ? t('Criar conquista','Create achievement') : t('Criar recompensa','Create reward'))),
          ] else
            for (final e in book.history) ListTile(title: Text(e['name']), subtitle: Text(e['day']),
              trailing: Text(e['seconds'] != null ? '${e["seconds"]} s' :
                e['used'] == true ? t('Usado','Used') : '${e["delta"]}')),
        ],
      ))),
    ));
  }
}
