import 'package:flutter/material.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import '../data/todo_period.dart';

Future<String?> pickTaskDate(
  BuildContext context,
  TodoPeriod period,
  int weekStart,
) async {
  final today = AppClock.today();
  final pt = Localizations.localeOf(context).languageCode == 'pt';
  if (period == TodoPeriod.all) return '';
  if (period == TodoPeriod.today) return today.dayKey;
  if (period == TodoPeriod.month) {
    final d = await showDatePicker(
      context: context,
      initialDate: today,
      currentDate: today,
      firstDate: DateTime(today.year - 1),
      lastDate: DateTime(today.year + 5, 12, 31),
      helpText: pt ? 'Escolha a data' : 'Choose a date',
    );
    return d?.dayKey;
  }
  var first = today.startOfWeek(weekStart);
  DateTime? picked;
  final dates = MaterialLocalizations.of(context);
  return showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (c) => SafeArea(
      child: StatefulBuilder(
        builder: (c, update) {
          void shift(int days) => update(() {
            first = first.addDays(days);
            picked = null;
          });
          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  pt ? 'Escolha o dia' : 'Choose a day',
                  style: Theme.of(c).textTheme.titleLarge,
                ),
                Row(
                  children: [
                    IconButton(
                      tooltip: pt ? 'Semana anterior' : 'Previous week',
                      onPressed: () => shift(-7),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Expanded(
                      child: Text(
                        '${dates.formatShortDate(first)} – ${dates.formatShortDate(first.addDays(6))}',
                        textAlign: TextAlign.center,
                      ),
                    ),
                    IconButton(
                      tooltip: pt ? 'Próxima semana' : 'Next week',
                      onPressed: () => shift(7),
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                Row(
                  children: [
                    for (final d in List.generate(7, first.addDays))
                      Expanded(
                        child: Semantics(
                          label: dates.formatFullDate(d),
                          selected: picked == d,
                          button: true,
                          child: InkWell(
                            key: ValueKey('week-day-${d.weekday}'),
                            onTap: () => update(() => picked = d),
                            child: Container(
                              margin: const EdgeInsets.symmetric(horizontal: 1),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                              decoration: BoxDecoration(
                                color: picked == d
                                    ? Theme.of(c).colorScheme.primaryContainer
                                    : Theme.of(
                                        c,
                                      ).colorScheme.surfaceContainerHigh,
                                borderRadius: BorderRadius.circular(12),
                                border: d == today
                                    ? Border.all(
                                        color: Theme.of(c).colorScheme.primary,
                                      )
                                    : null,
                              ),
                              child: Column(
                                children: [
                                  Text(dates.narrowWeekdays[d.weekday % 7]),
                                  Text(
                                    '${d.day}',
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                if (picked != null)
                  Text(
                    dates.formatFullDate(picked!),
                    textAlign: TextAlign.center,
                  ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: picked == null
                      ? null
                      : () => Navigator.pop(c, picked!.dayKey),
                  child: Text(pt ? 'Continuar' : 'Continue'),
                ),
              ],
            ),
          );
        },
      ),
    ),
  );
}
