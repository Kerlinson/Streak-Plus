import 'package:streak/core/widgets/app_confirm_dialog.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:streak/app/theme/app_tokens.dart';
import 'package:streak/core/extensions/inset_extensions.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/icons/habit_glyph.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/core/utils/app_snackbar.dart';
import 'package:streak/core/utils/responsive.dart';
import 'package:streak/core/widgets/app_empty_state.dart';
import 'package:streak/features/focus/state/focus_controller.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/habits/state/habits_controller.dart';
import 'package:streak/features/habits/state/notes_controller.dart';
import 'package:streak/core/express/express_page.dart';
import 'package:streak/core/minimal/minimal_kit.dart';
import 'package:streak/core/express/express_shapes.dart';
import 'package:streak/core/express/express_surface.dart';
import 'package:streak/core/express/express_type.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'package:streak/core/extensions/color_extensions.dart';

Future<void> confirmHabitRemoval(BuildContext context, List<Habit> items,
    {VoidCallback? onConfirmed}) async {
  if (items.isEmpty) return;
  final t = context.l10n;
  final count = items.length;
  final confirmed = await showAppConfirmDialog(
    context,
    title: t.delete_forever,
    message: [
      ...items.take(3).map((h) => h.name),
      if (count > 3) '+ ${count - 3}',
      '',
      count == 1 ? t.plus_confirm : t.plus_batch,
    ].join('\n'),
    confirmLabel: '${t.delete} ($count)',
  );

  if (confirmed != true || !context.mounted) return;
  final habits = context.read<HabitsController>();
  final notes = context.read<NotesController>();
  final focus = context.read<FocusController>();
  final messenger = ScaffoldMessenger.of(context);
  final colors = context.colors;
  final text = Theme.of(context).textTheme.bodyMedium?.copyWith(color: colors.onSurface);
  final ids = items.map((h) => h.id).toSet();
  habits.pendingRemoval(ids, true);
  try {
    final bar = messenger.showSnackBar(SnackBar(
      behavior: SnackBarBehavior.floating,
      width: hasSideRail(context) ? paneWidth : null,
      margin: hasSideRail(context) ? null : EdgeInsets.fromLTRB(16, 8, 16,
        MediaQuery.viewInsetsOf(context).bottom > 0 ? 12 :
        (MediaQuery.sizeOf(context).height * .17).clamp(96.0, 132.0).toDouble()),
      backgroundColor: colors.surfaceContainerHighest,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(count == 1 ? '${t.deleted_forever} · ${items.first.name}' : '${t.plus_deleted} · $count',
          maxLines: 2, overflow: TextOverflow.ellipsis, style: text),
        const SizedBox(height: 6),
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 1.0, end: 0.0),
          duration: const Duration(seconds: 8),
          builder: (_, value, _) => LinearProgressIndicator(value: value,
            color: colors.primary, minHeight: 3),
        ),
      ]),
      duration: const Duration(seconds: 8),
      persist: false,
      action: SnackBarAction(textColor: colors.primary, label: t.undo, onPressed: () {}),
    ));
    onConfirmed?.call();
    final reason = await bar.closed;
    if (reason != SnackBarClosedReason.timeout && reason != SnackBarClosedReason.swipe) return;
    for (final habit in items) {
      final current = habits.byId(habit.id);
      if (current == null || current.archivedAt != habit.archivedAt) continue;
      await habits.remove(habit.id);
    }
    notes.reload();
    focus.reload();
  } finally {
    habits.pendingRemoval(ids, false);
  }
}

class ArchivedHabitsPage extends StatefulWidget {
  const ArchivedHabitsPage({super.key});

  @override
  State<ArchivedHabitsPage> createState() => _ArchivedHabitsPageState();
}

class _ArchivedHabitsPageState extends State<ArchivedHabitsPage> {
  final selected = <String>{};
  bool selecting = false;
  String query = '';

  void toggle(String id) => setState(() {
    selecting = true;
    if (!selected.add(id)) selected.remove(id);
  });

  void resetSelection() => setState(() {
    selected.clear();
    selecting = false;
  });

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<HabitsController>();
    final t = context.l10n;
    final all = controller.archived;
    final archived = all.where((h) => h.name.toLowerCase().contains(query)).toList();
    final picked = archived.where((h) => selected.contains(h.id)).toList();
    final n = picked.length;
    final locale = Localizations.localeOf(context).toString();
    final style = context.watch<SettingsController>();
    final express = style.isExpressStyle;
    final minimal = style.isMinimalStyle;
    final list = archived.isEmpty && all.isNotEmpty
          ? Center(child: Text(t.todo_search_empty))
          : archived.isEmpty
          ? AppEmptyState(
              icon: LucideIcons.archive,
              title: context.l10n.archived_empty,
              message: context.l10n.archived_empty_sub,
            )
          : ListView.separated(
              padding: context.pagePadding(16, 12, 16, 28),
              itemCount: archived.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (_, index) {
                final habit = archived[index];
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onLongPress: () => toggle(habit.id),
                  onTap: selecting ? () => toggle(habit.id) : null,
                  child: Container(
                  padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
                  decoration: BoxDecoration(
                    color: express
                        ? expressSurface(context)
                        : context.colors.surfaceContainerHighest
                              .withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(express ? 24 : 18),
                    border: express ? expressHairline(context) : null,
                  ),
                  child: Column(children: [Row(
                    children: [
                      if (selecting)
                        Checkbox(value: selected.contains(habit.id), onChanged: (_) => toggle(habit.id))
                      else if (express)
                        ExpressBlob(
                          size: 42,
                          color: habit.color.shownIn(context).withValues(alpha: 0.16),
                          shape: ExpressShape.squircle,
                          child: HabitGlyph(
                            glyph: habit.icon,
                            color: habit.color.shownIn(context),
                            size: 19,
                          ),
                        )
                      else
                        Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: habit.color.shownIn(context).withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: HabitGlyph(
                          glyph: habit.icon,
                          color: habit.color.shownIn(context),
                          size: 19,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              habit.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: express
                                  ? ExpressType.headline.at(
                                      15.5,
                                      weight: 800,
                                      color: context.colors.onSurface,
                                    )
                                  : TextStyle(
                                      fontSize: 15.5,
                                      fontWeight: FontWeight.w700,
                                      color: context.colors.onSurface,
                                    ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              DateFormat.yMMMd(locale).format(habit.archivedAt!),
                              style: express
                                  ? ExpressType.body.at(
                                      12.5,
                                      weight: 600,
                                      color: context.tokens.muted,
                                    )
                                  : TextStyle(
                                      fontSize: 12.5,
                                      color: context.tokens.muted,
                                    ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (!selecting)
                    Wrap(alignment: WrapAlignment.end, children: [
                      TextButton.icon(
                        icon: const Icon(LucideIcons.rotateCcw, size: 17),
                        label: Text(t.restore),
                        onPressed: () => controller.restore(habit.id),
                      ),
                      TextButton.icon(
                        style: TextButton.styleFrom(foregroundColor: context.tokens.danger),
                        icon: const Icon(LucideIcons.trash2, size: 17),
                        label: Text(t.delete),
                        onPressed: () => confirmHabitRemoval(context, [habit]),
                      ),
                    ]),
                  ]),
                ));
              },
            );

    final body = Column(children: [
      if (all.isNotEmpty || query.isNotEmpty)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: TextField(
            decoration: InputDecoration(hintText: t.habits_search, prefixIcon: const Icon(Icons.search)),
            onChanged: (v) => setState(() {
              query = v.trim().toLowerCase();
              selected.clear();
            }),
          ),
        ),
      if (selecting)
        CheckboxListTile(
          controlAffinity: ListTileControlAffinity.leading,
          tristate: true,
          value: n == 0 ? false : n == archived.length ? true : null,
          title: Text(t.select_all),
          subtitle: Text(t.selected_count(n)),
          secondary: IconButton(icon: const Icon(Icons.close), tooltip: t.cancel, onPressed: resetSelection),
          onChanged: archived.isEmpty ? null : (_) => setState(() {
            selected.clear();
            if (n != archived.length) selected.addAll(archived.map((h) => h.id));
          }),
        )
      else if (archived.isNotEmpty)
        Align(alignment: AlignmentDirectional.centerEnd,
          child: TextButton.icon(onPressed: () => setState(() => selecting = true),
            icon: const Icon(Icons.checklist), label: Text(t.todo_select))),
      Expanded(child: list),
      if (selecting && n > 0) SafeArea(top: false, child: Wrap(spacing: 12, children: [
        FilledButton.tonal(
          onPressed: () async {
            resetSelection();
            for (final habit in picked) {
              await controller.restore(habit.id);
            }
            if (context.mounted) AppSnackbar.success(context, t.restored);
          },
          child: Text('${t.restore} ($n)'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: context.colors.error, foregroundColor: context.colors.onError),
          onPressed: () => confirmHabitRemoval(context, picked, onConfirmed: resetSelection),
          child: Text('${t.delete} ($n)'),
        ),
      ])),
    ]);
    return Scaffold(
      appBar: express
          ? expressBar()
          : AppBar(
              toolbarHeight: minimal ? 52 : null,
              leading: IconButton(
                icon: const Icon(LucideIcons.chevronLeft),
                onPressed: () => AppNavigator.pop(),
              ),
              title: minimal ? null : Text(context.l10n.archived_habits),
            ),
      body: express
          ? expressBody(title: context.l10n.archived_habits, child: body)
          : minimal
          ? minimalBody(title: context.l10n.archived_habits, child: body)
          : body,
    );
  }
}
