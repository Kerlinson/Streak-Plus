import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/statistics/data/habit_stats.dart';

String _t(BuildContext c,String pt,String en) =>
    Localizations.localeOf(c).languageCode == 'pt' ? pt : en;

class StatsScope {
  const StatsScope({this.categories = false,this.keys = const {}});
  final bool categories;
  final Set<String> keys;
  bool get all => keys.isEmpty;
  String get signature => categories.toString() + (keys.toList()..sort()).map((k) => '${k.length}:$k').join();
  List<Habit> habits(List<Habit> entries) => all ? HabitStats.counted(entries)
      : entries.where((h) => categories ? !h.tracking && keys.contains(h.category) : keys.contains(h.id)).toList();
  StatsScope remove(String key) => StatsScope(categories: categories,keys: {...keys}..remove(key));
}

class MultiStatsFilter extends StatelessWidget {
  const MultiStatsFilter({super.key,required this.habits,required this.scope,required this.onChanged});
  final List<Habit> habits;
  final StatsScope scope;
  final ValueChanged<StatsScope> onChanged;
  String categoryName(BuildContext c,String key) => key.isEmpty
      ? _t(c,'Sem categoria','Uncategorized') : c.categoryLabel(key);

  Future<void> pick(BuildContext c) async {
    var groups = scope.categories || scope.all;
    final selected = <String>{...scope.keys};
    final categories = habits.map((h) => h.category).toSet().toList()..sort();
    final result = await showModalBottomSheet<StatsScope>(
      context: c, showDragHandle: true,isScrollControlled: true,
      builder: (d) => StatefulBuilder(builder: (_,refresh) {
        final keys = groups ? categories : habits.map((h) => h.id).toList();
        final label = groups ? _t(d,'Categorias','Categories') : _t(d,'Hábitos','Habits');
        return SafeArea(child: SizedBox(height: MediaQuery.sizeOf(d).height * .72,
          child: Padding(padding: const EdgeInsets.fromLTRB(16,0,16,16),child: Column(children: [
            Text(_t(d,'Filtrar estatísticas','Filter statistics'),style: Theme.of(d).textTheme.titleLarge),
            const SizedBox(height: 16),
            SegmentedButton<bool>(segments: [
              ButtonSegment(value: true,label: Text(_t(d,'Categorias','Categories'))),
              ButtonSegment(value: false,label: Text(_t(d,'Hábitos','Habits'))),
            ],selected: {groups},onSelectionChanged: (v) => refresh(() {
              groups = v.first; selected.clear();
            })),
            CheckboxListTile(tristate: true, controlAffinity: ListTileControlAffinity.leading,
              title: Text(_t(d,'Selecionar tudo','Select all')),
              value: selected.isEmpty ? false : selected.length == keys.length ? true : null,
              onChanged: (_) => refresh(() {
                if (selected.length == keys.length) { selected.clear(); }
                else { selected.addAll(keys); }
              })),
            Expanded(child: ListView(children: [
              for (final key in keys) CheckboxListTile(
                title: Text(groups ? categoryName(d,key) : habits.firstWhere((h) => h.id == key).name),
                value: selected.contains(key),
                onChanged: (v) => refresh(() {
                  if (v == true) { selected.add(key); } else { selected.remove(key); }
                })),
            ])),
            SizedBox(width: double.infinity,child: FilledButton(
              onPressed: () => Navigator.pop(d,StatsScope(categories: groups,keys: Set.of(selected))),
              child: Text('${_t(d,"Aplicar","Apply")} · ${selected.length} $label'))),
            TextButton(onPressed: () => Navigator.pop(d,const StatsScope()),
              child: Text(_t(d,'Limpar filtro','Clear filter'))),
          ]))));
      }),
    );
    if (result != null && c.mounted) onChanged(result);
  }

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start,children: [
      OutlinedButton.icon(onPressed: () => pick(context),icon: const Icon(LucideIcons.slidersHorizontal,size: 18),
        label: Text(scope.all ? _t(context,'Filtrar estatísticas','Filter statistics')
          : '${scope.categories ? _t(context,"Categorias","Categories") : _t(context,"Hábitos","Habits")} · ${scope.keys.length}')),
      if (!scope.all) Wrap(spacing: 8,runSpacing: 4,children: [
        for (final key in scope.keys)
          InputChip(label: Text(scope.categories ? categoryName(context,key)
              : habits.where((h) => h.id == key).firstOrNull?.name ?? key),
            onDeleted: () => onChanged(scope.remove(key))),
      ]),
    ]),
  );
}
