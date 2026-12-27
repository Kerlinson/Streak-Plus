import 'package:flutter/material.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/widgets/number_keypad_dialog.dart';
import 'package:streak/features/focus/data/focus_intervals.dart';

class FocusIntervalEditor extends StatelessWidget {
  const FocusIntervalEditor({super.key, required this.value,
    required this.defaults, required this.onChanged, this.allowInherit = true});

  final FocusIntervals value;
  final FocusIntervals defaults;
  final ValueChanged<FocusIntervals> onChanged;
  final bool allowInherit;

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final effective = value.resolve(defaultLongBreak: defaults.longBreak,
      defaultRounds: defaults.rounds);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (allowInherit)
        SwitchListTile(contentPadding: EdgeInsets.zero,
          title: Text(t.plus_focus_inherit),
          value: value.inherits,
          onChanged: (on) => onChanged(on ? const FocusIntervals() : effective)),
      if (!allowInherit || !value.inherits) ...[
        ListTile(contentPadding: EdgeInsets.zero,
          title: Text(t.focus_long_break),
          subtitle: Text(effective.longBreak == 0
              ? t.plus_focus_disabled : t.minutes_short('${effective.longBreak}')),
          trailing: const Icon(Icons.edit_outlined),
          onTap: () async {
            final result = await showNumberKeypadDialog(context,
              title: t.focus_long_break,
              value: effective.longBreak.toDouble(),
              unit: t.unit_min_short, min: 0);
            if (result != null && context.mounted) {
              onChanged(FocusIntervals(longBreak: result.round().clamp(0, 120),
                rounds: effective.rounds));
            }
          }),
        Row(children: [
          Expanded(child: Text(t.plus_focus_cycle)),
          DropdownButton<int>(
            value: effective.rounds,
            items: [for (var n = 2; n <= 12; n++)
              DropdownMenuItem(value: n, child: Text('$n'))],
            onChanged: (n) { if (n != null) {
              onChanged(FocusIntervals(longBreak: effective.longBreak, rounds: n));
            }}),
        ]),
      ] else
        Text('${t.focus_long_break}: ${effective.longBreak == 0 ? t.plus_focus_disabled : t.minutes_short('${effective.longBreak}')} · ${t.plus_focus_cycle}: ${effective.rounds}',
          style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}
