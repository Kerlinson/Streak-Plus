import 'package:streak/features/habits/widgets/habit_card.dart';
import 'package:streak/features/habits/pages/period_widgets.dart';
import 'package:streak/core/widgets/app_search_field.dart';
import 'package:streak/features/habits/pages/habit_details_page.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/features/habits/state/habits_controller.dart';
import 'package:streak/features/habits/widgets/quant_preset_grid.dart';

class HabitOptions extends StatelessWidget {
  const HabitOptions({super.key});
  @override
  Widget build(BuildContext context) {
    final pt = Localizations.localeOf(context).languageCode == 'pt';
    return StatefulBuilder(
      builder: (c, refresh) {
        Widget toggle(String key, String title, [bool initial = true]) =>
            SwitchListTile(
              title: Text(title),
              value: LocalStore.setting(key, initial),
              onChanged: (v) async {
                await LocalStore.writeSetting(key, v);
                if (c.mounted) refresh(() {});
              },
            );
        return Column(
          children: [
            const PresetPreferences(),
            toggle(
              'plusAutoCategory',
              pt ? 'Usar a categoria aberta' : 'Use current category',
            ),
            toggle(
              'plusAutoColor',
              pt
                  ? 'Usar cor da categoria por padrão'
                  : 'Default to category color',
            ),
            toggle(
              'plusInCategory',
              pt
                  ? 'Ao ocultar, mostrar na categoria por padrão'
                  : 'When hiding, show in category by default',
              false,
            ),
          ],
        );
      },
    );
  }
}

class HiddenHabitsPage extends StatefulWidget {
  const HiddenHabitsPage({super.key});
  @override
  State<HiddenHabitsPage> createState() => _HiddenHabitsPageState();
}

class _HiddenHabitsPageState extends State<HiddenHabitsPage> {
  String query = '';
  String? group;
  bool selecting = false;
  final selected = <String>{};
  @override
  Widget build(BuildContext context) {
    final pt = Localizations.localeOf(context).languageCode == 'pt';
    final controller = context.watch<HabitsController>();
    final all = controller.habits.where((h) => h.hideAvoid).toList();
    final items = all
        .where((h) => inGroup(h, group) && h.name.toLowerCase().contains(query))
        .toList();
    Future<void> restore(Set<String> ids) async {
      for (final id in ids) {
        final h = controller.habits.where((x) => x.id == id).firstOrNull;
        if (h != null)
          await controller.update(
            h.copyWith(period: {...h.period, 'hideAvoid': false}),
          );
      }
      if (mounted) setState(() { selected.removeAll(ids); selecting = false; });
    }

    return Scaffold(
      appBar: AppBar(title: Text(pt ? 'Hábitos escondidos' : 'Hidden habits')),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(children: [
            AppSearchField(
              hint: pt ? 'Pesquisar hábito' : 'Search habits',
              onChanged: (v) => setState(() {
                selected.clear();
                query = v.trim().toLowerCase();
              }),
            ),
            const SizedBox(height: 12),
            if (all.isNotEmpty) PeriodGroups(all, group, (v) => setState(() {
              group = v;
              selected.clear();
            })),
            Expanded(child: ListView(children: [
            if (items.isEmpty)
              Center(
                child: Text(
                  pt ? 'Nenhum hábito escondido' : 'No hidden habits',
                ),
              )
            else if (!selecting)
              Align(alignment: AlignmentDirectional.centerEnd, child: TextButton.icon(
                icon: const Icon(Icons.checklist),
                label: Text(pt ? 'Selecionar' : 'Select'),
                onPressed: () => setState(() => selecting = true),
              ))
            else
              CheckboxListTile(
                controlAffinity: ListTileControlAffinity.leading,
                secondary: IconButton(icon: const Icon(Icons.close),
                  onPressed: () => setState(() { selected.clear(); selecting = false; })),
                title: Text(pt ? 'Selecionar tudo' : 'Select all'),
                value: items.every((h) => selected.contains(h.id)),
                onChanged: (v) => setState(() {
                  selected.clear();
                  if (v == true) selected.addAll(items.map((h) => h.id));
                }),
              ),
            for (final h in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: ManagedHabitCard(
                  habit: h,
                  selected: selecting ? selected.contains(h.id) : null,
                  onSelect: () => setState(() {
                    selecting = true;
                    if (!selected.add(h.id)) selected.remove(h.id);
                  }),
                  onOpen: () async {
                    await Navigator.of(context).push(MaterialPageRoute<void>(
                      builder: (_) => HabitDetailsPage(habitId: h.id)));
                    if (mounted) setState(() => selected.clear());
                  },
                  actions: [
                    Align(alignment: AlignmentDirectional.centerEnd,
                      child: TextButton.icon(
                        onPressed: () => restore({h.id}),
                        icon: const Icon(Icons.visibility_outlined),
                        label: Text(pt ? 'Exibir' : 'Show'),
                      )),
                  ],
                ),
              ),
            ])),
            if (selected.isNotEmpty)
              FilledButton(
                onPressed: () => restore({...selected}),
                child: Text(pt ? 'Exibir selecionados' : 'Show selected'),
              ),
          ]),
        ),
      ),
    );
  }
}

class InteractionOptions extends StatelessWidget {
  const InteractionOptions({super.key});
  @override
  Widget build(BuildContext context) {
    final pt = Localizations.localeOf(context).languageCode == 'pt';
    return StatefulBuilder(
      builder: (c, refresh) => Card(
        child: Column(
          children: [
            ListTile(
              leading: const Icon(Icons.undo),
              title: Text(
                pt
                    ? 'Aviso de exclusão de hábitos e tarefas'
                    : 'Habit and task deletion notice',
              ),
              trailing: DropdownButton<int>(
                value: LocalStore.setting('plusDeleteSeconds', 5),
                items: [
                  for (final n in [2, 3, 5, 7, 10])
                    DropdownMenuItem(value: n, child: Text('$n s')),
                ],
                onChanged: (n) async {
                  if (n == null) return;
                  await LocalStore.writeSetting('plusDeleteSeconds', n);
                  if (c.mounted) refresh(() {});
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
