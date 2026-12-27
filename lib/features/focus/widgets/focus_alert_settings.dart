import 'package:flutter/material.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/features/focus/data/focus_alert_preferences.dart';

class FocusAlertSettings extends StatefulWidget {
  const FocusAlertSettings({super.key});

  @override
  State<FocusAlertSettings> createState() => _FocusAlertSettingsState();
}

class _FocusAlertSettingsState extends State<FocusAlertSettings> {
  late FocusAlertPreferences _value = FocusAlertPreferences.load();

  void _update(FocusAlertPreferences value) => setState(() => _value = value);

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    return SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(t.plus_focus_alerts, style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(t.plus_focus_end_sound),
          value: _value.focusSound, onChanged: (v) => _update(_value.copyWith(focusSound: v))),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(t.plus_break_end_sound),
          value: _value.breakSound, onChanged: (v) => _update(_value.copyWith(breakSound: v))),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(t.plus_focus_vibration),
          value: _value.vibration, onChanged: (v) => _update(_value.copyWith(vibration: v))),
        const SizedBox(height: 12),
        Text('${t.plus_focus_alert_volume} · ${(_value.volume * 100).round()}%'),
        Slider(value: _value.volume, onChanged: (v) => _update(_value.copyWith(volume: v))),
        Text(t.plus_focus_alert_hint, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 16),
        FilledButton(onPressed: () async {
          await _value.save();
          if (context.mounted) Navigator.pop(context);
        }, child: Text(t.save)),
      ]),
    ));
  }
}

Future<void> showFocusAlertSettings(BuildContext context) => showModalBottomSheet<void>(
  context: context, showDragHandle: true, isScrollControlled: true,
  builder: (_) => const FocusAlertSettings(),
);
