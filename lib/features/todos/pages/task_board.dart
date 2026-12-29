import 'package:streak/core/extensions/date_extensions.dart';
import 'package:flutter/material.dart';
import 'package:streak/core/database/local_store.dart';
import '../data/todo.dart';

class TaskBoard extends StatefulWidget {
  const TaskBoard({
    super.key,
    required this.tasks,
    required this.toggle,
    required this.open,
    required this.matrix,
  });
  final List<Todo> tasks;
  final Future<void> Function(Todo) toggle;
  final ValueChanged<Todo> open;
  final bool matrix;
  @override
  State<TaskBoard> createState() => _BoardState();
}

class _BoardState extends State<TaskBoard> {
  bool get matrix => widget.matrix;
  final columns = List<String>.from(
    LocalStore.setting<List>('boardColumns', [
      'A fazer',
      'Em andamento',
      'Concluídas',
    ]),
  );
  final lanes = LocalStore.settingMap('boardLanes');
  final overrides = LocalStore.settingMap('matrixOverrides');
  int days = LocalStore.setting('matrixDays', 1);
  int priority = LocalStore.setting('matrixPriority', 2);
  List<String> get labels => matrix
      ? ['Fazer agora', 'Planejar', 'Delegar', 'Reavaliar', 'Sem classificação']
      : columns;
  int quadrant(Todo t) {
    final manual = overrides[t.id];
    if (manual is int) return manual;
    if (t.priority == TodoPriority.none) return 4;
    final urgent =
        t.due != null && !t.due!.isAfter(AppClock.today().addDays(days));
    return (urgent ? 0 : 1) + (t.priority.index >= priority ? 0 : 2);
  }

  Future<void> criteria() async {
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (c) => StatefulBuilder(
        builder: (c, refresh) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            children: [
              ListTile(title: Text('Urgente em até $days dia(s)')),
              Slider(
                value: days.toDouble(),
                max: 14,
                divisions: 14,
                onChanged: (v) => refresh(() => days = v.round()),
              ),
              ListTile(
                title: Text(
                  'Importância mínima: ${["", "Baixa", "Média", "Alta"][priority]}',
                ),
              ),
              Slider(
                value: priority.toDouble(),
                min: 1,
                max: 3,
                divisions: 2,
                onChanged: (v) => refresh(() => priority = v.round()),
              ),
              TextButton(
                onPressed: () {
                  overrides.clear();
                  LocalStore.writeSetting('matrixOverrides', overrides);
                  Navigator.pop(c);
                },
                child: const Text('Restaurar classificação automática'),
              ),
            ],
          ),
        ),
      ),
    );
    if (mounted) setState(() {});
    await LocalStore.writeSetting('matrixDays', days);
    await LocalStore.writeSetting('matrixPriority', priority);
  }

  int lane(Todo t) => matrix
      ? quadrant(t)
      : t.done
      ? 2
      : (lanes[t.id] as int?) ?? 0;
  Future<void> move(Todo t, int i) async {
    if (lane(t) == i) return;
    if (matrix) {
      setState(() => overrides[t.id] = i);
      await LocalStore.writeSetting('matrixOverrides', overrides);
      return;
    }
    if (t.done || i == 2) {
      await widget.toggle(t);
      if (!mounted || i == 2 || !t.done || t.seriesId != null) return;
    }
    setState(() => lanes[t.id] = i);
    await LocalStore.writeSetting('boardLanes', lanes);
  }

  Future<void> rename([int? i]) async {
    var name = i == null ? '' : columns[i];
    final result = await showDialog<String>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(i == null ? 'Nova coluna' : 'Renomear coluna'),
        content: TextFormField(
          initialValue: name,
          autofocus: true,
          maxLength: 36,
          onChanged: (v) => name = v,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(c, name.trim()),
            child: const Text('Salvar'),
          ),
        ],
      ),
    );
    if (!mounted ||
        result == null ||
        result.isEmpty ||
        columns.contains(result))
      return;
    setState(() {
      if (i == null) {
        columns.add(result);
      } else {
        columns[i] = result;
      }
    });
    await LocalStore.writeSetting('boardColumns', columns);
  }

  Widget tile(Todo t) {
    final card = Card(
      child: InkWell(
        onTap: () => widget.open(t),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 8, 0, 8),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  t.title,
                  maxLines: 4,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    decoration: t.done ? TextDecoration.lineThrough : null,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              PopupMenuButton<int>(
                tooltip: 'Mover para',
                onSelected: (i) => move(t, i),
                itemBuilder: (_) => [
                  for (final (i, label) in labels.indexed)
                    PopupMenuItem(
                      value: i,
                      enabled: i != lane(t),
                      child: Text(label),
                    ),
                ],
                icon: const Icon(Icons.drag_handle, size: 18),
              ),
            ],
          ),
        ),
      ),
    );
    return LongPressDraggable<Todo>(
      data: t,
      feedback: Material(
        color: Colors.transparent,
        child: SizedBox(width: 190, child: card),
      ),
      childWhenDragging: Opacity(opacity: .3, child: card),
      child: card,
    );
  }

  Widget section(int i, Color color) {
    final rows = widget.tasks.where((t) => lane(t) == i).toList();
    return DragTarget<Todo>(
      onAcceptWithDetails: (d) => move(d.data, i),
      builder: (c, hover, _) => Container(
        margin: const EdgeInsets.all(4),
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: color.withValues(alpha: hover.isEmpty ? 0.07 : 0.25),
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          children: [
            Row(
              children: [
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    labels[i],
                    style: TextStyle(fontWeight: FontWeight.bold, color: color),
                  ),
                ),
                Text('${rows.length}'),
                if (!matrix)
                  IconButton(
                    onPressed: () => rename(i),
                    icon: const Icon(Icons.edit_outlined, size: 16),
                  ),
              ],
            ),
            Expanded(
              child: ListView.builder(
                key: PageStorageKey('board-$matrix-$i'),
                itemCount: rows.length,
                itemBuilder: (_, j) => tile(rows[j]),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 0, 8, 100),
      child: LayoutBuilder(
        builder: (c, b) {
          if (matrix) {
            final colors = [
              Colors.redAccent,
              primary,
              Colors.orange,
              Colors.grey,
              primary,
            ];
            return SingleChildScrollView(
              child: Column(
                children: [
                  TextButton.icon(
                    onPressed: criteria,
                    icon: const Icon(Icons.tune),
                    label: Text('Critérios · até $days dia(s)'),
                  ),
                  for (final start in [0, 2])
                    SizedBox(
                      height: 205,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (final i in [start, start + 1])
                            Expanded(child: section(i, colors[i])),
                        ],
                      ),
                    ),
                  SizedBox(height: 166, child: section(4, primary)),
                ],
              ),
            );
          }
          return ListView(
            scrollDirection: Axis.horizontal,
            children: [
              for (final (i, _) in columns.indexed)
                SizedBox(
                  width: b.maxWidth > 780 ? b.maxWidth / 3 : b.maxWidth * .84,
                  child: section(
                    i,
                    [primary, Colors.amber, Colors.tealAccent][i % 3],
                  ),
                ),
              Align(
                alignment: Alignment.topCenter,
                child: TextButton.icon(
                  onPressed: () => rename(),
                  icon: const Icon(Icons.add),
                  label: const Text('Coluna'),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
