import 'package:flutter/material.dart';
import 'package:streak/core/widgets/return_top.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/core/i18n/l10n.dart';

class StatsView extends StatelessWidget {
  const StatsView({
    super.key,
    required this.habits,
    required this.choose,
    required this.filters,
    required this.year,
    required this.children,
    required this.padding,
  });
  final List<Habit> habits;
  final ValueChanged<String?> choose;
  final Widget filters, year;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  Future<void> search(BuildContext context) async {
    var query = '';
    final id = await showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (c) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
        child: FractionallySizedBox(
          heightFactor: .8,
          child: StatefulBuilder(
            builder: (c, refresh) {
              final results = habits
                  .where((h) => h.name.toLowerCase().contains(query))
                  .toList();
              final pt = Localizations.localeOf(c).languageCode == 'pt';
              return Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: TextField(
                      autofocus: true,
                      decoration: InputDecoration(
                        prefixIcon: const Icon(Icons.search),
                        hintText: pt ? 'Pesquisar hábito' : 'Find habit',
                      ),
                      onChanged: (s) =>
                          refresh(() => query = s.toLowerCase().trim()),
                    ),
                  ),
                  Expanded(
                    child: ListView(
                      children: [
                        ListTile(
                          title: Text(c.l10n.all),
                          onTap: () => Navigator.pop(c, ''),
                        ),
                        if (results.isEmpty)
                          ListTile(
                            title: Text(
                              pt
                                  ? 'Nenhum hábito encontrado'
                                  : 'No habits found',
                            ),
                          ),
                        for (final h in results)
                          ListTile(
                            title: Text(h.name),
                            subtitle: h.category.isEmpty
                                ? null
                                : Text(h.category),
                            onTap: () => Navigator.pop(c, h.id),
                          ),
                      ],
                    ),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
    if (id != null && context.mounted) choose(id.isEmpty ? null : id);
  }

  @override
  Widget build(BuildContext context) {
    final header = Material(
      color: Theme.of(context).colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Expanded(child: filters),
                IconButton(
                  tooltip: MaterialLocalizations.of(context).searchFieldLabel,
                  onPressed: () => search(context),
                  icon: const Icon(Icons.search),
                ),
              ],
            ),
            year,
          ],
        ),
      ),
    );
    final compact = MediaQuery.sizeOf(context).height < 420;
    return Column(
      children: [
        if (!compact) header,
        Expanded(
          child: ReturnTop(
            child: ListView(
              padding: padding,
              children: [if (compact) header, ...children],
            ),
          ),
        ),
      ],
    );
  }
}
