import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:streak/core/i18n/l10n.dart';

Future<int?> chooseSessionMinutes(BuildContext context, String name, int initial) =>
    showModalBottomSheet<int>(
      context: context, showDragHandle: true, isScrollControlled: true,
      builder: (_) => _Minutes(name: name, initial: initial),
    );

class _Minutes extends StatefulWidget {
  const _Minutes({required this.name, required this.initial});
  final String name;
  final int initial;
  @override
  State<_Minutes> createState() => _MinutesState();
}

class _MinutesState extends State<_Minutes> {
  late int selected = widget.initial.clamp(0, 600).toInt();
  late int value = selected;
  int revision = 0;
  @override
  Widget build(BuildContext context) => SafeArea(
    child: SingleChildScrollView(padding: const EdgeInsets.all(20),
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(widget.name, style: Theme.of(context).textTheme.titleLarge),
        Text(context.l10n.focus_duration),
        FittedBox(fit: BoxFit.scaleDown, child: CupertinoTheme(
          data: CupertinoThemeData(brightness: Theme.of(context).brightness),
          child: CupertinoTimerPicker(
            key: ValueKey(revision),
            mode: CupertinoTimerPickerMode.hm,
            initialTimerDuration: Duration(minutes: selected),
            onTimerDurationChanged: (d) => setState(() => value = d.inMinutes),
          ),
        )),
        Wrap(spacing: 8, children: [
          for (final m in [15, 25, 45, 60])
            ChoiceChip(label: Text(context.l10n.minutes_short('$m')), selected: m == value,
              onSelected: (_) => setState(() { selected = value = m; revision++; })),
        ]),
        const SizedBox(height: 12),
        FilledButton(onPressed: value > 600 ? null : () => Navigator.pop(context, value),
          child: Text(value > 600 ? '≤ 600 min' : value == 0 ? context.l10n.focus_flowtime
            : '${context.l10n.focus_start} · ${context.l10n.minutes_short('$value')}')),
      ]),
    ),
  );
}
