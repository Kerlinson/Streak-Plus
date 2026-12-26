import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/features/todos/state/todos_controller.dart';

class TodoCleanupTile extends StatelessWidget {
  const TodoCleanupTile({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final current = context.select<TodosController, int>((c) => c.retention);
    return ListTile(
      leading: const Icon(Icons.auto_delete_outlined),
      title: Text(t.plus_cleanup),
      subtitle: Text(current == 0 ? t.off : t.count_days(current)),
      trailing: const Icon(Icons.chevron_right),
      onTap: () async {
        const presets = [0, 3, 7, 30];
        var custom = !presets.contains(current);
        var days = current;
        var typed = custom ? current.toString() : '';
        final value = await showDialog<int>(
          context: context,
          builder: (dialog) => StatefulBuilder(
            builder: (_, change) => AlertDialog(
              scrollable: true,
              title: Text(t.plus_cleanup),
              content: Column(mainAxisSize: MainAxisSize.min, children: [
                Wrap(spacing: 6, children: [
                  for (final d in presets)
                    ChoiceChip(
                      label: Text(d == 0 ? t.off : t.count_days(d)),
                      selected: !custom && days == d,
                      onSelected: (_) => change(() {
                        custom = false;
                        days = d;
                      }),
                    ),
                  ChoiceChip(
                    label: Text(t.custom),
                    selected: custom,
                    onSelected: (_) => change(() {
                      custom = true;
                      days = int.tryParse(typed) ?? -1;
                    }),
                  ),
                ]),
                if (custom)
                  TextFormField(
                    initialValue: typed,
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(labelText: '${t.days} (1–3650)'),
                    onChanged: (v) => change(() {
                      typed = v;
                      days = int.tryParse(v) ?? -1;
                    }),
                  ),
                const SizedBox(height: 12),
                Text(t.plus_cleanup_hint),
              ]),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dialog), child: Text(t.cancel)),
                FilledButton(
                  onPressed: days < (custom ? 1 : 0) || days > 3650
                      ? null : () => Navigator.pop(dialog, days),
                  child: Text(t.save),
                ),
              ],
            ),
          ),
        );
        if (value != null && context.mounted && current != value) {
          await context.read<TodosController>().setRetention(value);
        }
      },
    );
  }
}
