import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/icons/habit_glyph.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/core/utils/app_snackbar.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/habits/data/habit_presets.dart';
import 'package:streak/features/habits/pages/habit_form_page.dart';

class HabitPresetsPage extends StatefulWidget {
  const HabitPresetsPage({super.key, this.select = false});
  final bool select;

  @override
  State<HabitPresetsPage> createState() => _HabitPresetsPageState();
}

class _HabitPresetsPageState extends State<HabitPresetsPage> {
  Future<void> _edit([Habit? preset]) async {
    await AppNavigator.push<void>(HabitFormPage(
      template: preset,
      onSavePreset: (draft) => HabitPresets.save(draft, id: preset?.id),
    ));
    if (mounted) setState(() {});
  }

  Future<void> _delete(Habit preset) async {
    await HabitPresets.remove(preset.id);
    if (!mounted) return;
    setState(() {});
    AppSnackbar.action(context, context.l10n.plus_preset_deleted,
      label: context.l10n.undo, duration: const Duration(seconds: 8),
      onPressed: () async {
        await HabitPresets.restore(preset);
        if (mounted) setState(() {});
      });
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final presets = HabitPresets.read();
    return Scaffold(
      appBar: AppBar(title: Text(t.plus_presets)),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (presets.isEmpty)
            Padding(padding: const EdgeInsets.symmetric(vertical: 20),
              child: Text(t.plus_preset_empty)),
          for (final preset in presets)
            Card(child: ListTile(
              leading: CircleAvatar(backgroundColor: preset.color,
                child: HabitGlyph(glyph: preset.icon, size: 22, color: Colors.white)),
              title: Text(preset.name),
              subtitle: preset.description.isEmpty ? null : Text(preset.description),
              onTap: () => widget.select
                  ? Navigator.of(context).pop(preset) : _edit(preset),
              trailing: PopupMenuButton<String>(
                onSelected: (action) {
                  if (action == 'edit') {
                    _edit(preset);
                  } else {
                    _delete(preset);
                  }
                },
                itemBuilder: (_) => [
                  PopupMenuItem(value: 'edit', child: Text(t.edit)),
                  PopupMenuItem(value: 'delete', child: Text(t.delete)),
                ],
              ),
            )),
          const SizedBox(height: 12),
          OutlinedButton.icon(onPressed: () => _edit(),
            icon: const Icon(LucideIcons.plus), label: Text(t.plus_preset_new)),
        ],
      ),
    );
  }
}
