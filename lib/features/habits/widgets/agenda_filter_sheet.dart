import 'package:streak/core/widgets/streak_filter.dart';
import 'package:flutter/material.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/features/habits/data/agenda_filter.dart';

class AgendaFilterSheet extends StatefulWidget {
  const AgendaFilterSheet({super.key, required this.filter,
    required this.categories, required this.groups,
    required this.defaultHabits, required this.defaultTodos,
    required this.todosEnabled});
  final AgendaFilter filter;
  final Map<String, String> categories, groups;
  final bool defaultHabits, defaultTodos, todosEnabled;

  @override
  State<AgendaFilterSheet> createState() => _AgendaFilterSheetState();
}

class _AgendaFilterSheetState extends State<AgendaFilterSheet> {
  late bool habits = widget.filter.habits ?? widget.defaultHabits;
  late bool todos = widget.filter.todos ?? widget.defaultTodos;
  late final categories = widget.filter.categories.intersection(widget.categories.keys.toSet());
  late final groups = widget.filter.groups.intersection(widget.groups.keys.toSet());
  late AgendaStatus status = widget.filter.status;

  Widget choices(String title, Map<String, String> options, Set<String> selected) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 4, children: [
          StreakFilter(label: Text(context.l10n.plus_agenda_all),
            selected: selected.isEmpty, onSelected: (_) => setState(selected.clear)),
          for (final entry in options.entries)
            StreakFilter(label: Text(entry.value), selected: selected.contains(entry.key),
              onSelected: (value) => setState(() {
                if (value) { selected.add(entry.key); } else { selected.remove(entry.key); }
              })),
        ]),
      ]);

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    return SafeArea(child: Column(mainAxisSize: MainAxisSize.min, children: [
      Padding(padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Row(children: [
          Expanded(child: Text(t.plus_agenda_filter, style: Theme.of(context).textTheme.titleLarge)),
          TextButton(onPressed: () => Navigator.pop(context, const AgendaFilter()),
            child: Text(t.plus_agenda_clear)),
        ])),
      Flexible(child: SingleChildScrollView(padding: const EdgeInsets.all(20),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          CheckboxListTile(contentPadding: EdgeInsets.zero, title: Text(t.plus_agenda_habits),
            value: habits, onChanged: (v) => setState(() => habits = v ?? false)),
          if (widget.todosEnabled)
            CheckboxListTile(contentPadding: EdgeInsets.zero, title: Text(t.todos),
              value: todos, onChanged: (v) => setState(() => todos = v ?? false)),
          const SizedBox(height: 14),
          Text(t.plus_agenda_status, style: Theme.of(context).textTheme.titleMedium),
          Wrap(spacing: 8, children: [
            for (final (value, label) in [
              (AgendaStatus.all, t.plus_agenda_all),
              (AgendaStatus.pending, t.plus_agenda_pending),
              (AgendaStatus.completed, t.plus_agenda_completed),
            ])
              StreakFilter(label: Text(label), selected: status == value,
                onSelected: (_) => setState(() => status = value)),
          ]),
          if (habits) ...[const SizedBox(height: 20),
            choices(t.plus_agenda_categories, widget.categories, categories)],
          if (todos && widget.todosEnabled) ...[const SizedBox(height: 20),
            choices(t.plus_agenda_task_groups, widget.groups, groups)],
        ]))),
      Padding(padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
        child: SizedBox(width: double.infinity, child: FilledButton(
          onPressed: () => Navigator.pop(context, AgendaFilter(
            habits: habits == widget.defaultHabits ? null : habits,
            todos: !widget.todosEnabled || todos == widget.defaultTodos ? null : todos,
            categories: Set.of(categories), groups: Set.of(groups), status: status)),
          child: Text(t.plus_agenda_apply)))),
    ]));
  }
}
