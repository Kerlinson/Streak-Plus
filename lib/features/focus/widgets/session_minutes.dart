import 'package:flutter/services.dart';
import 'package:flutter/gestures.dart';
import 'package:streak/features/focus/widgets/focus_dial.dart';
import 'package:streak/features/focus/widgets/focus_setup_parts.dart' show FocusMode;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/features/focus/data/session_duration.dart';
import 'package:streak/features/focus/state/focus_controller.dart';
import 'package:streak/features/habits/data/habit.dart';

Future<int?> chooseSessionMinutes(BuildContext context, Habit habit, int initial) {
  final recent = recentSessionMinutes(
    context.read<FocusController>().sessions,
    habit.id,
  );
  return Navigator.of(context).push<int>(
    MaterialPageRoute<int>(
      fullscreenDialog: true,
      builder: (_) => SessionMinutesPage(
        name: habit.name,
        preset: habit.focusMinutes,
        recent: recent,
        initial: initial,
      ),
    ),
  );
}

class SessionMinutesPage extends StatefulWidget {
  const SessionMinutesPage({
    super.key,
    required this.name,
    required this.preset,
    required this.recent,
    required this.initial,
  });

  final String name;
  final int preset;
  final int? recent;
  final int initial;

  @override
  State<SessionMinutesPage> createState() => _SessionMinutesPageState();
}

class _SessionMinutesPageState extends State<SessionMinutesPage> {
  late DurationSource source = widget.initial == widget.preset
      ? DurationSource.habit
      : DurationSource.custom;
  late int custom = widget.initial.clamp(0, maxSessionMinutes).toInt();
  late final input = TextEditingController(text: '$custom');
  final editFocus = FocusNode();

  @override
  void dispose() {
    input.dispose();
    editFocus.dispose();
    super.dispose();
  }

  void choose(int value) {
    input.text = '$value';
    setState(() => custom = value);
  }

  void edit() {
    editFocus.requestFocus();
    input.selection = TextSelection(baseOffset: 0, extentOffset: input.text.length);
  }
  bool submitted = false;

  int get minutes => switch (source) {
        DurationSource.habit => widget.preset,
        DurationSource.recent => widget.recent!,
        DurationSource.custom => custom,
      };

  String label(int value) => value == 0
      ? context.l10n.focus_flowtime
      : context.l10n.minutes_short('$value');

  Widget option(DurationSource choice, String title, String subtitle) {
    final enabled = choice != DurationSource.recent || widget.recent != null;
    final selected = source == choice;
    return ListTile(
      selected: selected,
      enabled: enabled,
      leading: Icon(selected ? Icons.radio_button_checked : Icons.radio_button_off),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: enabled ? () => setState(() => source = choice) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final valid = minutes >= 0 && minutes <= maxSessionMinutes &&
        (source != DurationSource.custom || input.text.isNotEmpty);
    return LayoutBuilder(builder: (context, bounds) {
    final wide = bounds.maxWidth >= 720;
    final dial = Center(child: Listener(
      onPointerSignal: (event) {
        if (event is! PointerScrollEvent || event.scrollDelta.dy == 0) return;
        GestureBinding.instance.pointerSignalResolver.register(event, (_) {
          final next = minutes - event.scrollDelta.dy.sign.toInt();
          source = DurationSource.custom;
          choose(next.clamp(0, maxSessionMinutes));
        });
      },
      child: FocusDial(
        mode: minutes == 0 ? FocusMode.flow : FocusMode.timer,
        minutes: minutes.clamp(0, maxSessionMinutes),
        breakMinutes: 0,
        color: Theme.of(context).colorScheme.primary,
        size: (bounds.maxWidth - 32).clamp(0.0, 244.0).toDouble(),
        onMinutes: (value) {
          source = DurationSource.custom;
          choose(value);
        },
        onCustom: () {
          if (source == DurationSource.custom) {
            edit();
            return;
          }
          final selected = minutes;
          source = DurationSource.custom;
          choose(selected);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) edit();
          });
        },
      ),
    ));
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(strings.focus_duration),
      ),
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Row(children: [
                if (wide) ...[dial, const SizedBox(width: 24)],
                Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(widget.name, style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 16),
                option(DurationSource.habit, strings.plus_duration_habit, label(widget.preset)),
                option(
                  DurationSource.recent,
                  strings.plus_duration_recent,
                  widget.recent == null ? strings.plus_duration_empty : label(widget.recent!),
                ),
                option(DurationSource.custom, strings.plus_duration_choose, label(custom)),
                if (source == DurationSource.custom) ...[
                  const SizedBox(height: 8),
                  if (!wide) dial,
                  const SizedBox(height: 12),
                  Center(child: SizedBox(width: 180, child: TextField(
                    controller: input,
                    focusNode: editFocus,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(3),
                    ],
                    textAlign: TextAlign.center,
                    decoration: InputDecoration(
                      labelText: strings.focus_duration,
                      suffixText: strings.unit_min_short,
                      border: const OutlineInputBorder(),
                    ),
                    onChanged: (s) => setState(() => custom = int.tryParse(s) ?? 0),
                  ))),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    children: [
                      for (final m in [15, 25, 45, 60])
                        ChoiceChip(
                          label: Text(label(m)),
                          selected: m == custom,
                          onSelected: (_) => choose(m),
                        ),
                    ],
                  ),
                ],
                const SizedBox(height: 24),
                Center(
                  child: FilledButton(
                    onPressed: !valid ? null : () {
                      if (submitted) return;
                      submitted = true;
                      Navigator.pop(context, minutes);
                    },
                    child: Text(valid
                        ? '${strings.focus_start} · ${label(minutes)}'
                        : '≤ ${label(maxSessionMinutes)}'),
                  ),
                ),
                ])),
              ]),
            ),
          ),
        ),
      ),
    );
    });
  }
}
