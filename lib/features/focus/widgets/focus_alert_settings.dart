import 'package:streak/core/database/local_store.dart';
import '../state/focus_audio.dart';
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
    final mobile = Platform.isAndroid || Platform.isIOS;
    Widget phase(bool rest) {
      final sound = rest ? _value.breakSound : _value.focusSound;
      final vib = mobile && _value.vibrates(rest);
      final labels = pt ? ['Sem alerta','Som','Vibração','Som e vibração'] : ['Off','Sound','Vibration','Sound and vibration'];
      final index = (sound ? 1 : 0) + (vib ? 2 : 0);
      return Card(child: ListTile(
        leading: Icon(rest ? Icons.bed_outlined : Icons.timer_outlined),
        title: Text(rest ? t.focus_break : t.focus),
        subtitle: DropdownButtonHideUnderline(child: DropdownButton<int>(
          isExpanded: true, isDense: true, value: index,
          items: [for (int i=0; i<(mobile ? 4 : 2); i++) DropdownMenuItem(value:i,child:Text(labels[i]))],
          onChanged: (i) {
            if (i == null) return;
            _update(rest ? _value.copyWith(breakSound:i.isOdd,breakVibration:i>=2)
              : _value.copyWith(focusSound:i.isOdd,vibration:i>=2));
          },
        )),
      ));
    }
    String duration(int n) => n == 0 ? (pt ? 'Até desligar' : 'Until stopped') : n % 60 == 0 ? '${n ~/ 60} min' : '$n s';
    return SafeArea(child: SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
      child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(pt ? 'Fim da etapa' : 'End of phase', style: Theme.of(context).textTheme.titleMedium),
        phase(false), phase(true),
        const SizedBox(height: 12),
        Text(pt ? 'Duração do alerta' : 'Alert duration'),
        Wrap(spacing: 6, children: [
          for (final n in [15,30,60,0]) ChoiceChip(label:Text(duration(n)),selected:_value.seconds==n,
            onSelected: (_) => _update(_value.copyWith(seconds:n))),
          ActionChip(label:Text([15,30,60,0].contains(_value.seconds) ? (pt ? 'Mais' : 'More') : duration(_value.seconds)),
            onPressed: () async {
              final n = await showModalBottomSheet<int>(context:context,builder:(c)=>SafeArea(child:ListView(shrinkWrap:true,children:[
                for(final i in [5,10,15,30,45,60,120,180,240,300,600,900,1200,0])
                  ListTile(title:Text(duration(i)),selected:i==_value.seconds,onTap:()=>Navigator.pop(c,i)),
              ])));
              if(mounted && n!=null) _update(_value.copyWith(seconds:n));
            }),
        ]),
        if(Platform.isAndroid) SwitchListTile(contentPadding:EdgeInsets.zero,
          title:Text(pt?'Definir volume inicial':'Set initial media volume'),
          subtitle:Text(pt?'Os botões de volume continuam funcionando durante o alerta.':'Volume buttons still work during the alert.'),value:_value.overrideVolume,
          onChanged:(v)=>_update(_value.copyWith(overrideVolume:v))),
        if(Platform.isAndroid && _value.overrideVolume) SwitchListTile(contentPadding:EdgeInsets.zero,
          title:Text(pt?'Restaurar volume ao final':'Restore volume afterwards'),value:_value.restoreVolume,
          onChanged:(v)=>_update(_value.copyWith(restoreVolume:v))),
        SwitchListTile(contentPadding: EdgeInsets.zero,
          title: Text(pt ? 'Mostrar +1 min' : 'Show +1 min'),
          subtitle: Text(pt ? 'Pede confirmação antes de adicionar tempo.' : 'Requests confirmation before adding time.'),
          value: _value.showMinute,
          onChanged: (v) => _update(_value.copyWith(showMinute: v))),
        const SizedBox(height: 12),
        Text('${t.plus_focus_alert_volume} · ${(_value.volume * 100).round()}%'),
        Slider(value: _value.volume, onChanged: (v) => _update(_value.copyWith(volume: v))),
        OutlinedButton.icon(icon:const Icon(Icons.volume_up_outlined),label:Text(pt?'Testar alerta':'Test alert'),onPressed:() async {
          final sound = LocalStore.setting('focusAlert','');
          if(Platform.isAndroid) {
            await playAndroidAlert(_value, sound, false, preview:true);
          } else {
            if(_value.vibration) await vibrateForFocus();
            if(_value.focusSound) await FocusAudio.alert(sound,alertVolume:_value.volume,durationSeconds:3);
          }
        }),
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

