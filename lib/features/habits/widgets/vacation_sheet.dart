import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/habits/data/vacation.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:streak/app/theme/app_tokens.dart';
import 'package:streak/core/express/express_shapes.dart';
import 'package:streak/core/express/express_switch.dart';
import 'package:streak/core/i18n/date_labels.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/widgets/sheet_type.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/habits/state/habits_controller.dart';
import 'package:streak/features/habits/widgets/minimal_form_fields.dart';
import 'package:streak/features/settings/state/settings_controller.dart';

String vacationSummary(BuildContext context, Habit habit) {
  if (habit.isOnVacation) return context.l10n.paused;
  final days = [...habit.restDays]
    ..sort((a, b) => (a - Habit.weekStart + 7) % 7 - (b - Habit.weekStart + 7) % 7);
  if (days.isEmpty) return context.l10n.off;
  final labels = WeekdayLabels.shortMonFirst(
    Localizations.localeOf(context).languageCode,
  );
  return days.map((day) => labels[day - 1]).join(', ');
}

Future<void> showVacationSheet(BuildContext context, {required Habit habit}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => _VacationSheet(habitId: habit.id),
  );
}

class _VacationSheet extends StatelessWidget {
  const _VacationSheet({required this.habitId});

  final String habitId;

  @override
  Widget build(BuildContext context) {
    final habit = context.watch<HabitsController>().byId(habitId);
    if (habit == null) return const SizedBox.shrink();

    final express = context.watch<SettingsController>().isExpressStyle;
    final accent = context.tokens.info;
    final on = habit.isOnVacation;
    final today = AppClock.today();
    final t = context.l10n;
    final fmt = DateFormat.yMMMd(t.localeName);
    final periods = habit.vacations.where((v) =>
        v.end == null || !v.end!.isBefore(today)).toList()
      ..sort((a,b) => a.start.compareTo(b.start));

    return SafeArea(
      top: false,
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (express)
                  ExpressBlob(
                    size: 44,
                    color: accent.withValues(alpha: 0.18),
                    shape: ExpressShape.flower,
                    child: Icon(LucideIcons.palmtree, size: 20, color: accent),
                  )
                else
                  Icon(LucideIcons.palmtree, size: 22, color: accent),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    context.l10n.vacation_mode,
                    style: sheetTitleStyle(context, size: 18),
                  ),
                ),
                const SizedBox(width: 10),
                if (express)
                  ExpressSwitch(
                    value: on,
                    tint: accent,
                    onChanged: (value) => _setVacation(context, habit, value),
                  )
                else
                  Switch(
                    value: on,
                    onChanged: (value) => _setVacation(context, habit, value),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              on ? context.l10n.vacation_on_desc : context.l10n.vacation_off_desc,
              style: sheetBodyStyle(context, size: 13),
            ),
            if (on && habit.vacationEnd != null) ...[
              const SizedBox(height: 6),
              Text(
                context.l10n.vacation_until(
                  DateFormat.MMMEd(context.l10n.localeName)
                      .format(habit.vacationEnd!),
                ),
                style: sheetHeadingStyle(context, size: 13, color: accent),
              ),
            ],
            if (!on) ...[
              const SizedBox(height: 14),
              Text(
                context.l10n.vacation_for,
                style: sheetHeadingStyle(context, size: 13),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final days in const [1, 3, 7, 14, 30])
                    if (!periods.any((p) => !p.start.isAfter(today.addDays(days - 1))))
                    CompactPill(
                      label: days == 1
                          ? context.l10n.today
                          : context.l10n.count_days(days),
                      selected: false,
                      color: accent,
                      onTap: () => context
                          .read<HabitsController>()
                          .setVacation(habit.id, true, days: days),
                    ),
                ],
              ),
            ],
            for (final period in periods)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('${fmt.format(period.start)} – ${period.end == null ? '∞' : fmt.format(period.end!)}'),
                subtitle: period.end == null ? null : Text(
                  '${t.focus_resume} · ${fmt.format(period.end!.addDays(1))}'),
                onTap: () => _edit(context, habit, period),
                trailing: Row(mainAxisSize: MainAxisSize.min, children: [
                  IconButton(icon: const Icon(Icons.edit_outlined), tooltip: t.edit,
                    onPressed: () => _edit(context, habit, period)),
                  IconButton(icon: const Icon(Icons.close), tooltip: t.cancel,
                    onPressed: () {
                      final keep = period.start.isBefore(today)
                          ? period.copyWith(end: today.addDays(-1)) : null;
                      context.read<HabitsController>().replacePause(habit.id, period, keep);
                    }),
                ]),
              ),
            TextButton.icon(
              icon: const Icon(Icons.calendar_month_outlined),
              label: Text(t.custom),
              onPressed: () => _edit(context, habit, null),
            ),
            const SizedBox(height: 22),
            Text(
              context.l10n.rest_days,
              style: sheetHeadingStyle(
                context,
                color: express ? context.colors.primary : null,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              context.l10n.rest_days_desc,
              style: sheetBodyStyle(context, size: 12.5),
            ),
            const SizedBox(height: 14),
            CompactWeekdays(
              selected: habit.restDays,
              accent: accent,
              onChanged: (days) {
                context.read<HabitsController>().setRestDays(habit.id, days);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context, Habit habit, VacationPeriod? previous) async {
    final t = context.l10n;
    final fmt = DateFormat.yMMMd(t.localeName);
    final today = AppClock.today();
    var start = previous?.start ?? today;
    if (previous == null && start.isBefore(habit.startedAt)) start = habit.startedAt;
    var end = previous?.end ?? start;
    var resume = previous == null || previous.end != null;
    var mute = previous?.mute ?? true;
    final first = start.isBefore(habit.startedAt) ? start : habit.startedAt;
    final last = DateTime(9999, 12, 31);
    final result = await showDialog<VacationPeriod>(
      context: context,
      builder: (dialog) => StatefulBuilder(builder: (ctx, change) {
        Future<void> pick(bool beginning) async {
          final date = await showDatePicker(
            context: ctx, initialDate: beginning ? start : end,
            firstDate: beginning ? first : start, lastDate: last,
          );
          if (!ctx.mounted || date == null) return;
          change(() {
            if (beginning) start = date;
            if (!beginning || end.isBefore(start)) end = date;
          });
        }
        final overlap = habit.vacations.any((p) => p != previous &&
          (!resume || !p.start.isAfter(end)) && (p.end == null || !p.end!.isBefore(start)));
        return AlertDialog(
          scrollable: true,
          title: Text(t.vacation_mode),
          contentPadding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            ListTile(title: Text(t.sched_start), subtitle: Text(fmt.format(start)),
              trailing: const Icon(Icons.calendar_month), onTap: () => pick(true)),
            SwitchListTile(title: Text(t.plus_resume), value: resume,
              onChanged: (v) => change(() => resume = v)),
            if (resume) ...[
              ListTile(title: Text(t.repeat_until), subtitle: Text(fmt.format(end)),
                trailing: const Icon(Icons.calendar_month), onTap: () => pick(false)),
              Text(t.count_days(end.epochDay - start.epochDay + 1)),
              Text('${t.focus_resume} · ${fmt.format(end.addDays(1))}'),
            ],
            SwitchListTile(title: Text(t.plus_mute), value: mute,
              onChanged: (v) => change(() => mute = v)),
            if (overlap) Text(t.plus_overlap, style: TextStyle(color: ctx.colors.error)),
          ]),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialog), child: Text(t.cancel)),
            FilledButton(onPressed: overlap ? null : () => Navigator.pop(dialog,
              VacationPeriod(start: start, end: resume ? end : null,
                bulk: previous?.bulk ?? false, mute: mute)), child: Text(t.save)),
          ],
        );
      }),
    );
    if (result != null && context.mounted) {
      await context.read<HabitsController>().replacePause(habit.id, previous, result);
    }
  }

  void _setVacation(BuildContext context, Habit habit, bool value) {
    if (value && habit.vacations.any((p) => p.start.isAfter(AppClock.today()))) {
      _edit(context, habit, null);
      return;
    }
    context.read<HabitsController>().setVacation(habit.id, value);
  }
}
