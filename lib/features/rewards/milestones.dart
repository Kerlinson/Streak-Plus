import 'package:flutter/material.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/room/data/coin_ledger.dart';

class Milestones {
  final reached = <int, List<DateTime>>{
    1: [],
    3: [],
    for (final step in CoinLedger.steps) step.$1: [],
  };
  int current = 0, best = 0;
  Milestones(Habit h) {
    final end = h.reportDay;
    for (var d = h.startedAt.atMidnight; !d.isAfter(end); d = d.addDays(1)) {
      final done = h.isCompletedOn(d);
      if (h.kind == HabitKind.negative) {
        if (h.isPausedOn(d) && !h.isRelapseOn(d)) continue;
      } else if (!done &&
          (!h.isScheduledOn(d) || h.isNeutralOn(d) || h.isChanceDay(d))) {
        continue;
      }
      if (done) {
        current++;
        if (current > best) best = current;
        reached[current]?.add(d);
      } else if (h.kind == HabitKind.negative ||
          d.isBefore(end) ||
          h.isArchived) {
        current = 0;
      }
    }
  }
}

class MilestoneLink extends StatelessWidget {
  final List<Habit> habits;
  const MilestoneLink(this.habits, {super.key});
  @override
  Widget build(BuildContext context) {
    final pt = Localizations.localeOf(context).languageCode == 'pt';
    final list = habits
        .where(
          (h) =>
              !h.hideAvoid &&
              (h.kind == HabitKind.negative ||
                  h.interval == HabitInterval.daily),
        )
        .toList();
    if (list.isEmpty) return const SizedBox.shrink();
    final label = pt ? 'Marcos diários' : 'Daily milestones';
    return Card(
      child: ListTile(
        leading: const Icon(Icons.emoji_events_outlined),
        title: Text(label),
        subtitle: Text(
          pt
              ? 'Sequências e vezes alcançadas'
              : 'Streaks and milestones reached',
        ),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute<void>(
            builder: (c) => Scaffold(
              appBar: AppBar(title: Text(label)),
              body: SafeArea(
                child: ListView.builder(
                  padding: const EdgeInsets.all(12),
                  itemCount: list.length,
                  itemBuilder: (c, i) {
                    final h = list[i];
                    final m = Milestones(h);
                    return Card(
                      child: ExpansionTile(
                        key: PageStorageKey(h.id),
                        leading: Icon(
                          Icons.local_fire_department_outlined,
                          color: h.color,
                        ),
                        title: Text(h.name),
                        subtitle: Text(
                          [
                            if (h.isArchived) pt ? 'Arquivado' : 'Archived',
                            pt
                                ? 'Atual ${m.current} · Recorde ${m.best}'
                                : 'Current ${m.current} · Best ${m.best}',
                          ].join(' · '),
                        ),
                        children: [
                          for (final e in m.reached.entries)
                            ListTile(
                              leading: Icon(
                                e.value.isEmpty
                                    ? Icons.lock_outline
                                    : Icons.emoji_events,
                                color: e.value.isEmpty ? null : Colors.amber,
                              ),
                              title: Text(
                                pt
                                    ? '${e.key} dias · ${e.value.length}×'
                                    : '${e.key} days · ${e.value.length}×',
                              ),
                              subtitle: e.value.isEmpty
                                  ? LinearProgressIndicator(
                                      value: (m.current / e.key).clamp(
                                        0.0,
                                        1.0,
                                      ),
                                    )
                                  : Text(
                                      MaterialLocalizations.of(
                                        c,
                                      ).formatMediumDate(e.value.last),
                                    ),
                              onTap: e.value.isEmpty
                                  ? null
                                  : () => showModalBottomSheet<void>(
                                      context: c,
                                      showDragHandle: true,
                                      builder: (sheet) => SafeArea(
                                        child: ListView(
                                          shrinkWrap: true,
                                          children: [
                                            for (final day in e.value.reversed)
                                              ListTile(
                                                title: Text(
                                                  MaterialLocalizations.of(
                                                    sheet,
                                                  ).formatFullDate(day),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    ),
                            ),
                        ],
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
