import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/utils/cover_storage.dart';
import 'package:streak/services/notification_service.dart';
import 'event.dart';

const _icons = [
  Icons.celebration_outlined,
  Icons.school_outlined,
  Icons.mic_none,
  Icons.star_outline,
  Icons.event,
];
const _colors = [
  Colors.lightBlue,
  Colors.deepPurpleAccent,
  Colors.orange,
  Colors.teal,
  Colors.pinkAccent,
];
final _changes = ValueNotifier(0);
List<Event> readEvents() {
  final events = <Event>[];
  for (final row in LocalStore.setting<List>('plusDates', const [])) {
    try {
      events.add(Event.read(jsonDecode(row)));
    } catch (e) {
      debugPrint('Data inválida: $e');
    }
  }
  return events;
}

Future<void> _edit(BuildContext context, [Event? event]) async {
  final result = await Navigator.push<Event>(
    context,
    MaterialPageRoute(builder: (_) => _Editor(event)),
  );
  if (result == null) return;
  final events = readEvents()..removeWhere((e) => e.id == result.id);
  if (result.name.isNotEmpty) events.add(result);
  await LocalStore.writeSetting(
    'plusDates',
    events.map((e) => jsonEncode(e.toMap())).toList(),
  );
  _changes.value++;
  try {
    await NotificationService().scheduleEvent(result);
  } catch (e) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Não foi possível atualizar o lembrete.')),
      );
  }
}

class DatesPage extends StatelessWidget {
  const DatesPage({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Datas'),
      actions: [
        IconButton(
          tooltip: 'Nova contagem',
          onPressed: () => _edit(context),
          icon: const Icon(Icons.add),
        ),
      ],
    ),
    body: ValueListenableBuilder(
      valueListenable: _changes,
      builder: (c, _, _) {
        final now = DateTime.now();
        final events = readEvents()
          ..sort((a, b) => a.display(now).compareTo(b.display(now)));
        if (events.isEmpty)
          return Center(
            child: FilledButton.icon(
              onPressed: () => _edit(c),
              icon: const Icon(Icons.add),
              label: const Text('Nova contagem'),
            ),
          );
        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 8, 12, 130),
          children: [for (final e in events) _card(c, e)],
        );
      },
    ),
  );
}

Widget _card(BuildContext c, Event e, {bool small = false, DateTime? day}) {
  final now = DateTime.now();
  final d = day == null
      ? e.display(now)
      : e.occurrence(e.index(DateTime(day.year, day.month, day.day, 23, 59)));
  final diff = d.epochDay - now.epochDay;
  final count = diff.abs() == 1 ? '1 dia' : '${diff.abs()} dias';
  final label = diff == 0
      ? 'Hoje'
      : diff < 0
      ? 'Há $count'
      : 'Em $count';
  final image = e.cover.isNotEmpty && File(e.cover).existsSync();
  return Card(
    clipBehavior: Clip.antiAlias,
    child: Stack(
      children: [
        if (image)
          Positioned.fill(
            child: Image.file(
              File(e.cover),
              cacheWidth: 900,
              fit: BoxFit.cover,
              errorBuilder: (_, _, _) => const SizedBox.shrink(),
            ),
          ),
        if (image)
          const Positioned.fill(child: ColoredBox(color: Colors.black54)),
        Padding(
          padding: EdgeInsets.symmetric(vertical: small ? 0 : 18),
          child: ListTile(
            textColor: image ? Colors.white : null,
            leading: Icon(_icons[e.icon], color: _colors[e.color]),
            title: Text(
              e.name,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              '$label · ${MaterialLocalizations.of(c).formatShortDate(d)} · ${TimeOfDay.fromDateTime(d).format(c)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
            onTap: () => _edit(c, e),
            trailing: const Icon(Icons.chevron_right),
          ),
        ),
      ],
    ),
  );
}

class DateStrip extends StatelessWidget {
  const DateStrip({super.key, this.day});
  final DateTime? day;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _changes,
    builder: (c, _, _) {
      final events = readEvents()
          .where((e) => day == null ? e.pin : e.agenda && e.occurs(day!))
          .toList();
      if (events.isEmpty) return const SizedBox.shrink();
      return SizedBox(
        height: 92,
        child: PageView(
          children: [
            for (final e in events) _card(c, e, small: true, day: day),
          ],
        ),
      );
    },
  );
}

class _Editor extends StatefulWidget {
  const _Editor(this.event);
  final Event? event;
  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final e =
      widget.event ??
      Event(const Uuid().v4(), '', DateTime.now().add(const Duration(days: 1)));
  late String name = e.name, cover = e.cover;
  late DateTime at = e.at;
  late int mode = e.mode,
      interval = e.interval,
      lead = e.lead,
      icon = e.icon,
      color = e.color;
  late bool pin = e.pin, agenda = e.agenda, elapsed = e.elapsed;
  final form = GlobalKey<FormState>();
  void save([bool remove = false]) {
    if (!remove && !form.currentState!.validate()) return;
    Navigator.pop(
      context,
      Event(
        e.id,
        remove ? '' : name.trim(),
        at,
        mode: mode,
        interval: interval,
        lead: lead,
        icon: icon,
        color: color,
        cover: cover,
        pin: pin,
        agenda: agenda,
        elapsed: elapsed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(widget.event == null ? 'Nova contagem' : 'Editar contagem'),
      actions: [
        TextButton(onPressed: () => save(), child: const Text('Salvar')),
      ],
    ),
    body: SafeArea(
      child: Form(
        key: form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            if (cover.isNotEmpty)
              Image.file(
                File(cover),
                height: 120,
                cacheWidth: 900,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const SizedBox.shrink(),
              ),
            ListTile(
              leading: const Icon(Icons.image_outlined),
              title: const Text('Alterar capa'),
              onTap: () async {
                final path = await CoverStorage.pick();
                if (mounted && path != null) setState(() => cover = path);
              },
              trailing: cover.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () => setState(() => cover = ''),
                      icon: const Icon(Icons.close),
                    ),
            ),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: false, label: Text('Regressiva')),
                ButtonSegment(value: true, label: Text('Dias decorridos')),
              ],
              selected: {elapsed},
              onSelectionChanged: (s) => setState(() => elapsed = s.first),
            ),
            TextFormField(
              initialValue: name,
              decoration: const InputDecoration(labelText: 'Nome da contagem'),
              onChanged: (v) => name = v,
              validator: (v) => v!.trim().isEmpty ? 'Informe o nome' : null,
            ),
            Wrap(
              children: [
                for (final (i, g) in _icons.indexed)
                  IconButton(
                    onPressed: () => setState(() => icon = i),
                    icon: Icon(g, color: i == icon ? _colors[color] : null),
                  ),
              ],
            ),
            Wrap(
              children: [
                for (final (i, g) in _colors.indexed)
                  IconButton(
                    onPressed: () => setState(() => color = i),
                    icon: Icon(
                      i == color ? Icons.check_circle : Icons.circle,
                      color: g,
                    ),
                  ),
              ],
            ),
            ListTile(
              title: Text(
                MaterialLocalizations.of(context).formatMediumDate(at),
              ),
              leading: const Icon(Icons.calendar_month),
              onTap: () async {
                final d = await showDatePicker(
                  context: context,
                  initialDate: at,
                  firstDate: DateTime(1900),
                  lastDate: DateTime(2200),
                );
                if (mounted && d != null)
                  setState(
                    () => at = DateTime(
                      d.year,
                      d.month,
                      d.day,
                      at.hour,
                      at.minute,
                    ),
                  );
              },
              trailing: TextButton(
                child: Text(TimeOfDay.fromDateTime(at).format(context)),
                onPressed: () async {
                  final t = await showTimePicker(
                    context: context,
                    initialTime: TimeOfDay.fromDateTime(at),
                  );
                  if (mounted && t != null)
                    setState(
                      () => at = DateTime(
                        at.year,
                        at.month,
                        at.day,
                        t.hour,
                        t.minute,
                      ),
                    );
                },
              ),
            ),
            DropdownButtonFormField<int>(
              initialValue: mode,
              decoration: const InputDecoration(labelText: 'Repetir'),
              items: [
                for (final (i, v) in [
                  'Nunca',
                  'Anualmente',
                  'Mensalmente',
                  'A cada N dias',
                ].indexed)
                  DropdownMenuItem(value: i, child: Text(v)),
              ],
              onChanged: (v) => setState(() => mode = v!),
            ),
            if (mode == 3)
              TextFormField(
                key: const ValueKey('interval'),
                initialValue: '$interval',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Intervalo em dias',
                ),
                validator: (v) {
                  interval = int.tryParse(v!) ?? 0;
                  return interval < 1 || interval > 3650
                      ? 'Use 1 a 3650 dias'
                      : null;
                },
              ),
            SwitchListTile(
              title: const Text('Lembrete'),
              value: lead >= 0,
              onChanged: (v) => setState(() => lead = v ? 60 : -1),
            ),
            if (lead >= 0)
              TextFormField(
                key: const ValueKey('lead'),
                initialValue: '$lead',
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(
                  labelText: 'Minutos antes do evento',
                ),
                validator: (v) {
                  final n = int.tryParse(v!);
                  if (n == null || n < 0 || n > 525600)
                    return 'Use 0 a 525600 minutos';
                  lead = n;
                  return null;
                },
              ),
            SwitchListTile(
              title: const Text('Mostrar na Agenda'),
              value: agenda,
              onChanged: (v) => setState(() => agenda = v),
            ),
            SwitchListTile(
              title: const Text('Fixar em Hoje'),
              value: pin,
              onChanged: (v) => setState(() => pin = v),
            ),
            if (widget.event != null)
              TextButton(
                onPressed: () async {
                  final yes = await showDialog<bool>(
                    context: context,
                    builder: (c) => AlertDialog(
                      title: const Text('Excluir contagem?'),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(c),
                          child: const Text('Cancelar'),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(c, true),
                          child: const Text('Excluir'),
                        ),
                      ],
                    ),
                  );
                  if (mounted && yes == true) save(true);
                },
                child: const Text('Excluir contagem'),
              ),
          ],
        ),
      ),
    ),
  );
}
