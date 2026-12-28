import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../settings/state/settings_controller.dart';
import '../../../core/i18n/l10n.dart';

class MarkPreference extends StatelessWidget {
  const MarkPreference({super.key});
  @override
  Widget build(BuildContext context) {
    final pt = Localizations.localeOf(context).languageCode == 'pt';
    final settings = context.watch<SettingsController>();
    final options = pt ? ['Nunca', 'Somente dias anteriores', 'Sempre']
        : ['Never', 'Past days only', 'Always'];
    return ListTile(
      leading: const Icon(Icons.verified_user_outlined),
      title: Text(pt ? 'Perguntar antes de marcar' : 'Ask before marking'),
      subtitle: Text(options[settings.markConfirmation]),
      trailing: PopupMenuButton<int>(
        initialValue: settings.markConfirmation, onSelected: settings.setMarkConfirmation,
        icon: const Icon(Icons.unfold_more),
        itemBuilder: (_) => [
          for (var i = 0; i < options.length; i++)
            PopupMenuItem(value: i, child: Text(options[i])),
        ]),
    );
  }
}

Future<bool> confirmHabitMark(BuildContext context, String name, DateTime date) async {
  final pt = Localizations.localeOf(context).languageCode == 'pt';
  return await showModalBottomSheet<bool>(
    context: context, showDragHandle: true, isScrollControlled: true,
    builder: (sheet) => SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(pt ? 'Marcar hábito?' : 'Mark habit?', style: Theme.of(sheet).textTheme.titleLarge),
        ListTile(contentPadding: EdgeInsets.zero, title: Text(name),
          subtitle: Text(MaterialLocalizations.of(sheet).formatFullDate(date))),
        OverflowBar(spacing: 12, children: [
          TextButton(onPressed: () => Navigator.pop(sheet, false), child: Text(context.l10n.cancel)),
          FilledButton(onPressed: () => Navigator.pop(sheet, true),
            child: Text(pt ? 'Confirmar' : 'Confirm')),
        ]),
      ]),
    )),
  ) ?? false;
}
