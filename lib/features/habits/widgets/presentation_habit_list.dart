import 'package:flutter/material.dart';
import 'habit_heatmap.dart';
import 'today_layout_sheet.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/core/extensions/color_extensions.dart';
import 'package:streak/core/extensions/inset_extensions.dart';
import 'package:streak/core/icons/habit_glyph.dart';
import 'package:streak/core/utils/amount_format.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/habits/widgets/swipe_check.dart';
import 'package:streak/features/rewards/rewards.dart';
import 'package:streak/features/settings/data/presentation_preferences.dart';

/// An optional presentation only. Completion and editing remain owned by HomePage.
class PresentationHabitList extends StatelessWidget {
  const PresentationHabitList({super.key, required this.layout,
    required this.habits, required this.header, required this.onOpen,
    required this.onToggle, required this.onLongPress, this.onSwipe,
    this.period, this.mode = HeatmapMode.week, this.onDay, this.inspect,
    this.fold, this.more = const []});

  final DateTime? period;
  final HeatmapMode mode;
  final void Function(Habit, DateTime)? onDay, inspect;
  final ItemLayout layout;
  final List<Habit> habits;
  final Widget header;
  final ValueChanged<Habit> onOpen, onToggle, onLongPress;
  final ValueChanged<Habit>? onSwipe;
  final Widget? fold;
  final List<Habit> more;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
    final columns = layout == ItemLayout.grid && box.maxWidth >= 320
        ? (box.maxWidth >= 850 ? 3 : 2) : 1;
    Widget tile(BuildContext context, Habit habit) {
      final child = _tile(context, habit);
      if (layout != ItemLayout.automatic) return child;
      return TodayCalendarCard(calendar: HabitHeatmap(
        key: ValueKey((habit.id, mode, period)), period: period,
        habit: habit, mode: mode, compact: true,
        onToggle: (day) => onDay?.call(habit, day),
        onLongPress: (day) => inspect?.call(habit, day),
      ), child: child);
    }
    final mainRows = (habits.length + columns - 1) ~/ columns;
    final extraRows = (more.length + columns - 1) ~/ columns;
    final extraStart = 1 + mainRows + (fold == null ? 0 : 1);
    return ListView.builder(
      padding: context.pagePadding(16, 8 + MediaQuery.paddingOf(context).top, 16, 124),
      itemCount: extraStart + extraRows,
      itemBuilder: (rowContext, index) {
        if (index == 0) return header;
        if (fold != null && index == mainRows + 1) return fold!;
        final extra = index >= extraStart;
        final entries = extra ? more : habits;
        final first = (index - (extra ? extraStart : 1)) * columns;
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (var j = 0; j < columns; j++) ...[
                if (j > 0) const SizedBox(width: 12),
                Expanded(
                  child: first + j < entries.length
                      ? tile(rowContext, entries[first + j])
                      : const SizedBox.shrink(),
                ),
              ],
            ],
          ),
        );
      },
    );
  });

  Widget _tile(BuildContext context, Habit habit) {
    final day = AppClock.today();
    final done = habit.isCompletedOn(day);
    final tint = habit.color.shownIn(context);
    final plain = layout == ItemLayout.minimal;
    final grid = layout == ItemLayout.grid;
    final compact = layout == ItemLayout.compact || plain;
    final count = habit.completions[day.dayKey]?.count ?? 0.0;
    final quant = habit.kind == HabitKind.quantitative && !habit.isScale;
    final progress = habit.progressOn(day, count);
    final corners = BorderRadius.circular(16);
    final icon = HabitGlyph(glyph: habit.icon, size: 25, color: tint);
    final check = Checkbox(value: done, activeColor: tint,
      onChanged: (_) => onToggle(habit));
    final title = Text(rewardTitle(habit), maxLines: 2, overflow: TextOverflow.ellipsis,
      style: Theme.of(context).textTheme.titleSmall);
    final amount = quant ? Text(
      habit.hasGoal ? '${formatAmount(count)} / ${formatAmount(habit.goalOn(day))} ${habit.unitLabel}'
        : '${formatAmount(count)} ${habit.unitLabel}',
      style: Theme.of(context).textTheme.bodySmall,
      maxLines: 2, overflow: TextOverflow.ellipsis) : null;
    final details = Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      title,
      if (amount != null) amount,
      if (quant && habit.hasGoal && !habit.capsAmount && !plain)
        Padding(padding: const EdgeInsets.only(top: 6), child: LinearProgressIndicator(
          value: done || progress.reachedGoal ? 1 : progress.fraction.clamp(0.0, 1.0).toDouble(),
          color: tint, minHeight: 4, borderRadius: BorderRadius.circular(4))),
    ]);
    return SwipeCheck(done: done, tint: tint, corners: corners,
      onSwipe: onSwipe == null ? null : () => onSwipe!(habit),
      child: Material(
        color: plain ? Colors.transparent : Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: corners,
        child: InkWell(
          borderRadius: corners, onTap: () => onOpen(habit),
          onLongPress: () => onLongPress(habit),
          child: Padding(padding: EdgeInsets.all(compact ? 8 : 16),
            child: grid
                ? Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [icon, const Spacer(), check]), details,
                  ])
                : Row(children: [
                    if (!plain) ...[icon, const SizedBox(width: 10)],
                    Expanded(child: details), check,
                  ]),
          ),
        ),
      ),
    );
  }
}
