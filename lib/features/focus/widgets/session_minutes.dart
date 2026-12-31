import 'package:flutter/services.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/features/focus/data/session_duration.dart';
import 'package:streak/features/focus/state/focus_controller.dart';
import 'package:streak/features/habits/data/habit.dart';

Future<int?> chooseSessionMinutes(
  BuildContext context,
  Habit habit,
  int initial,
) {
  final recent = recentSessionMinutes(
    context.read<FocusController>().sessions,
    habit.id,
  );
  return showModalBottomSheet<int>(
    context: context,
    useSafeArea: true,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => SessionMinutesPage(
      name: habit.name,
      preset: habit.focusMinutes,
      recent: recent,
      initial: initial,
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
      leading: Icon(
        selected ? Icons.radio_button_checked : Icons.radio_button_off,
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: enabled ? () => setState(() => source = choice) : null,
    );
  }

  @override
  Widget build(BuildContext context) {
    final strings = context.l10n;
    final valid =
        minutes >= 0 &&
        minutes <= maxSessionMinutes &&
        (source != DurationSource.custom || input.text.isNotEmpty);
    return Material(child: SafeArea(
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          MediaQuery.viewInsetsOf(context).bottom + 12,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: [
                    Row(
                      children: [
                        const BackButton(),
                        Expanded(
                          child: Text(
                            strings.focus_duration,
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      widget.name,
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                    const SizedBox(height: 16),
                    option(
                      DurationSource.habit,
                      strings.plus_duration_habit,
                      label(widget.preset),
                    ),
                    if (widget.recent != null)
                      option(
                        DurationSource.recent,
                        strings.plus_duration_recent,
                        widget.recent == null
                            ? strings.plus_duration_empty
                            : label(widget.recent!),
                      ),
                    option(
                      DurationSource.custom,
                      strings.plus_duration_choose,
                      label(custom),
                    ),
                    if (source == DurationSource.custom) ...[
                      const SizedBox(height: 8),

                      const SizedBox(height: 12),
                      Row(
                        children: [
                          IconButton(
                            onPressed: custom > 0
                                ? () => choose(custom - 1)
                                : null,
                            icon: const Icon(Icons.remove),
                          ),
                          Expanded(
                            child: TextField(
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
                              onChanged: (s) =>
                                  setState(() => custom = int.tryParse(s) ?? 0),
                            ),
                          ),
                          IconButton(
                            onPressed: custom < maxSessionMinutes
                                ? () => choose(custom + 1)
                                : null,
                            icon: const Icon(Icons.add),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Wrap(
                        alignment: WrapAlignment.center,
                        spacing: 8,
                        children: [
                          for (final m in [10, 15, 45, 60])
                            ChoiceChip(
                              label: Text(label(m)),
                              selected: m == custom,
                              onSelected: (_) => choose(m),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 24),
                  ],
                ),
              ),
            ),
            if (valid && minutes > 0)
              Text(
                MaterialLocalizations.of(context)
                    .formatTimeOfDay(
                      TimeOfDay.fromDateTime(
                        DateTime.now().add(Duration(minutes: minutes)),
                      ),
                    )
                    .replaceFirst(
                      RegExp('^'),
                      Localizations.localeOf(context).languageCode == 'pt'
                          ? 'Termina às '
                          : 'Ends at ',
                    ),
              ),
            Center(
              child: FilledButton(
                onPressed: !valid
                    ? null
                    : () {
                        if (submitted) return;
                        submitted = true;
                        Navigator.pop(context, minutes);
                      },
                child: Text(
                  valid
                      ? '${strings.focus_start} · ${label(minutes)}'
                      : '≤ ${label(maxSessionMinutes)}',
                ),
              ),
            ),
          ],
        ),
      ),
    ));
  }
}
