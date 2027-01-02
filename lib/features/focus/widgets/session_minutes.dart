import 'package:flutter/services.dart';
import 'package:streak/core/database/local_store.dart';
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
      habitId: habit.id,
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
    this.habitId,
    required this.name,
    required this.preset,
    required this.recent,
    required this.initial,
  });

  final String? habitId;
  final String name;
  final int preset;
  final int? recent;
  final int initial;

  @override
  State<SessionMinutesPage> createState() => _SessionMinutesPageState();
}

class _SessionMinutesPageState extends State<SessionMinutesPage> {
  String get _key => 'focusStartChoice:${widget.habitId}';
  late final String saved = widget.habitId == null ? '' : LocalStore.setting(_key, '');
  late DurationSource source = saved == 'recent' && widget.recent != null
      ? DurationSource.recent
      : saved == 'custom' ? DurationSource.custom
      : saved == 'habit' || widget.initial == widget.preset
          ? DurationSource.habit : DurationSource.custom;
  late int custom = (saved == 'custom'
      ? LocalStore.setting<int>('$_key:minutes', widget.initial)
      : widget.initial).clamp(0, maxSessionMinutes).toInt();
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
    setState(() { source = DurationSource.custom; custom = value; });
  }

  bool editing = false;
  bool submitted = false;

  int get minutes => switch (source) {
    DurationSource.habit => widget.preset,
    DurationSource.recent => widget.recent!,
    DurationSource.custom => custom,
  };

  String label(int value) {
    if (value == 0) return context.l10n.focus_flowtime;
    if (value < 60) return context.l10n.minutes_short('$value');
    final rest = value % 60;
    return '${value ~/ 60}h${rest == 0 ? '' : ' ${context.l10n.minutes_short('$rest')}'}';
  }

  Widget option(DurationSource choice, String title, String subtitle) =>
      ChoiceChip(
        selected: source == choice,
        label: Text('$title · $subtitle'),
        onSelected: (_) {
          editFocus.unfocus();
          setState(() => source = choice);
        },
      );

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
                    Wrap(alignment: WrapAlignment.center, spacing: 8, children: [
                      option(DurationSource.habit, Localizations.localeOf(context).languageCode == 'pt' ? 'Padrão' : 'Default', label(widget.preset)),
                      if (widget.recent != null)
                        option(DurationSource.recent, Localizations.localeOf(context).languageCode == 'pt' ? 'Última' : 'Last', label(widget.recent!)),
                    ]),
                    const SizedBox(height: 14),
                    Row(children: [
                      IconButton.filledTonal(onPressed: minutes > 0 ? () => choose(minutes - 1) : null, icon: const Icon(Icons.remove)),
                      Expanded(child: source == DurationSource.custom && editing
                        ? TextField(controller: input, focusNode: editFocus, autofocus: true,
                            keyboardType: TextInputType.number, textAlign: TextAlign.center,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly, LengthLimitingTextInputFormatter(3)],
                            decoration: InputDecoration(suffixText: strings.unit_min_short),
                            onSubmitted: (_) => setState(() => editing = false),
                            onChanged: (v) => setState(() => custom = int.tryParse(v) ?? 0))
                        : TextButton(
                            onPressed: () {
                              choose(minutes);
                              setState(() => editing = true);
                              input.selection = TextSelection(baseOffset: 0, extentOffset: input.text.length);
                            },
                            child: FittedBox(child: Text(label(minutes), style: Theme.of(context).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.bold))))),
                      IconButton.filledTonal(onPressed: minutes < maxSessionMinutes ? () => choose(minutes + 1) : null, icon: const Icon(Icons.add)),
                    ]),
                    const SizedBox(height: 12),
                    Wrap(alignment: WrapAlignment.center, spacing: 8, runSpacing: 4, children: [
                      for (final m in [15, 25, 45, 60, 90, 120])
                        ChoiceChip(label: Text(label(m)), selected: minutes == m && source == DurationSource.custom,
                          onSelected: (_) { editFocus.unfocus(); choose(m); setState(() => editing = false); }),
                    ]),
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
            SizedBox(width: double.infinity,
              child: FilledButton(
                onPressed: !valid
                    ? null
                    : () {
                        if (submitted) return;
                        submitted = true;
                        if (widget.habitId != null) {
                          LocalStore.writeSetting(_key, source.name);
                          if (source == DurationSource.custom) {
                            LocalStore.writeSetting('$_key:minutes', minutes);
                          }
                        }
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
