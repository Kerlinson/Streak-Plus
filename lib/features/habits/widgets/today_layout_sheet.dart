import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../settings/data/presentation_preferences.dart';
import '../../settings/state/settings_controller.dart';
import 'habit_heatmap.dart';
import 'package:intl/intl.dart';
import '../../../core/extensions/date_extensions.dart';

Future<void> showTodayLayouts(BuildContext context) {
  final settings = context.read<SettingsController>();
  final pt = Localizations.localeOf(context).languageCode == 'pt';
  final options = [
    (ItemLayout.compact, Icons.view_list_outlined, pt ? 'Lista compacta' : 'Compact list'),
    (ItemLayout.list, Icons.view_agenda_outlined, pt ? 'Cartões' : 'Cards'),
    (ItemLayout.automatic, Icons.calendar_month_outlined, pt ? 'Calendário' : 'Calendar'),
    (ItemLayout.grid, Icons.grid_view, pt ? 'Grade' : 'Grid'),
    (ItemLayout.minimal, Icons.format_list_bulleted, pt ? 'Minimalista' : 'Minimal'),
  ];
  return showModalBottomSheet<void>(
    context: context, useSafeArea: true, isScrollControlled: true, showDragHandle: true,
    builder: (sheet) => SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(pt ? 'Layout de hoje' : 'Today layout', style: Theme.of(sheet).textTheme.titleLarge),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (_, box) => Wrap(spacing: 12, runSpacing: 12, children: [
          for (final (layout, icon, label) in options)
            SizedBox(width: (box.maxWidth - 12) / 2,
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                  backgroundColor: settings.habitLayout == layout && !settings.autoToday
                      ? Theme.of(sheet).colorScheme.secondaryContainer : null),
                onPressed: () {
                  settings.setItemLayout(layout, habits: true);
                  Navigator.pop(sheet);
                },
                child: Column(children: [
                  Icon(icon, size: 46), const SizedBox(height: 6),
                  Text(label, textAlign: TextAlign.center),
                ]),
              )),
        ])),
        SwitchListTile.adaptive(
          title: Text(pt ? 'Automático' : 'Automatic'),
          subtitle: Text(pt ? 'Segue o estilo do app e o espaço disponível.' : 'Uses app style and available space.'),
          value: settings.autoToday,
          onChanged: (v) {
            settings.setAutoToday(v);
            Navigator.pop(sheet);
          }),
        SwitchListTile.adaptive(
          title: Text(pt ? 'Compactar cartões padrão' : 'Compact default cards'),
          value: settings.compactCards,
          onChanged: (v) {
            settings.setCompactCards(v);
            Navigator.pop(sheet);
          }),
      ]),
    )),
  );
}

class TodayCalendarCard extends StatelessWidget {
  const TodayCalendarCard({super.key, required this.child, required this.calendar});
  final Widget child;
  final HabitHeatmap calendar;

  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 14),
    child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [
      child, const SizedBox(height: 12), calendar,
    ])),
  );
}

class PeriodNavigation extends StatelessWidget {
  const PeriodNavigation({super.key, required this.mode, required this.anchor, required this.onChange});
  final HeatmapMode mode;
  final DateTime anchor;
  final ValueChanged<DateTime> onChange;

  @override
  Widget build(BuildContext context) {
    final locale = Localizations.localeOf(context).languageCode;
    final first = anchor.startOfWeek(context.watch<SettingsController>().weekStart);
    final date = DateFormat.yMMMd(locale);
    final label = switch (mode) {
      HeatmapMode.year => '${anchor.year}',
      HeatmapMode.month => DateFormat.yMMMM(locale).format(anchor),
      _ => '${date.format(first)} – ${date.format(first.addDays(6))}',
    };
    DateTime shift(int n) => switch (mode) {
      HeatmapMode.year => DateTime(anchor.year + n),
      HeatmapMode.month => DateTime(anchor.year, anchor.month + n),
      _ => first.addDays(7 * n),
    };
    return Row(children: [
      IconButton(icon: const Icon(Icons.chevron_left), onPressed: () => onChange(shift(-1))),
      Expanded(child: TextButton(onPressed: () => onChange(AppClock.today()),
        child: Text(label, textAlign: TextAlign.center))),
      IconButton(icon: const Icon(Icons.chevron_right),
        onPressed: shift(1).isAfter(AppClock.today()) ? null : () => onChange(shift(1))),
    ]);
  }
}
