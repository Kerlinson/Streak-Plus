import 'dart:io';
import '../data/focus_vibration.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../state/focus_controller.dart';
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
    final pt = Localizations.localeOf(context).languageCode == 'pt';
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
        if (Platform.isAndroid || Platform.isIOS) ...[
        SwitchListTile(contentPadding: EdgeInsets.zero, title: Text(pt ? 'Vibrar ao terminar o foco' : 'Vibrate after focus'),
          value: _value.vibration, onChanged: (v) => _update(_value.copyWith(vibration: v))),
        SwitchListTile(contentPadding: EdgeInsets.zero,
          title: Text(pt ? 'Vibrar ao terminar o descanso' : 'Vibrate after break'),
          value: _value.vibrates(true), onChanged: (v) => _update(_value.copyWith(breakVibration: v))),
        if (Platform.isAndroid)
          SwitchListTile(contentPadding: EdgeInsets.zero,
            title: Text(pt ? 'Repetir até tocar' : 'Repeat until acknowledged'),
            subtitle: Text(pt ? 'Repete quando a sessão aguarda uma ação.' : 'Repeats while the session waits for an action.'),
            value: _value.repeatVibration,
            onChanged: (v) => _update(_value.copyWith(repeatVibration: v))),
        OutlinedButton.icon(icon: const Icon(Icons.vibration), onPressed: () async {
          final available = await vibrateForFocus();
          if (!available && context.mounted) {
            ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(
              pt ? 'Vibração indisponível' : 'Vibration unavailable')));
          }
        }, label: Text(pt ? 'Testar vibração' : 'Test vibration')),
        ],
        SwitchListTile(contentPadding: EdgeInsets.zero,
          title: Text(pt ? 'Mostrar +1 min' : 'Show +1 min'),
          subtitle: Text(pt ? 'Pede confirmação antes de adicionar tempo.' : 'Requests confirmation before adding time.'),
          value: _value.showMinute,
          onChanged: (v) => _update(_value.copyWith(showMinute: v))),
        const SizedBox(height: 12),
        Text('${t.plus_focus_alert_volume} · ${(_value.volume * 100).round()}%'),
        Slider(value: _value.volume, onChanged: (v) => _update(_value.copyWith(volume: v))),
        Text(t.plus_focus_alert_hint, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 16),
        FilledButton(onPressed: () async {
          await _value.save();
          if (context.mounted) {
            context.read<FocusController?>()?.refreshAlertSettings();
            Navigator.pop(context);
          }
        }, child: Text(t.save)),
      ]),
    ));
  }
}

