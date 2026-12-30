import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:streak/core/utils/cover_storage.dart';
import 'library.dart';

String tr(BuildContext c, String pt, String en) =>
    Localizations.localeOf(c).languageCode == 'pt' ? pt : en;
const libraryIcons = [
  Icons.sports_esports_outlined,
  Icons.movie_outlined,
  Icons.tv,
  Icons.menu_book,
  Icons.auto_stories,
  Icons.live_tv,
  Icons.school_outlined,
  Icons.workspace_premium_outlined,
  Icons.photo_album_outlined,
  Icons.headphones,
  Icons.podcasts,
  Icons.collections_bookmark_outlined,
  Icons.palette_outlined,
];
IconData shelfIcon(RecordData s) =>
    libraryIcons[number(s, 'type').clamp(0, libraryIcons.length - 1).toInt()];
Color shelfColor(BuildContext c, RecordData s) =>
    s['color'] is int ? Color(s['color']) : Theme.of(c).colorScheme.primary;
String unitLabel(BuildContext c, RecordData s) => !isCount(s)
    ? ''
    : switch (s['unit']) {
        'p' => tr(c, 'páginas', 'pages'),
        'ep' => tr(c, 'episódios', 'episodes'),
        'ch' => tr(c, 'capítulos', 'chapters'),
        'lesson' => tr(c, 'aulas', 'lessons'),
        'min' => tr(c, 'minutos', 'minutes'),
        _ => s['unit'] as String? ?? '',
      };
String modeLabel(BuildContext c, String m) => switch (m) {
  'record' => tr(c, 'Registro livre', 'Free record'),
  'count' => tr(c, 'Por quantidade', 'By quantity'),
  _ => tr(c, 'Por situação', 'By status'),
};
List<String> itemStates(BuildContext c, RecordData s) => [
  tr(c, 'Quero começar', 'Wishlist'),
  switch (number(s, 'type')) {
    0 => tr(c, 'Jogando', 'Playing'),
    1 || 2 || 5 => tr(c, 'Assistindo', 'Watching'),
    3 || 4 => tr(c, 'Lendo', 'Reading'),
    _ => tr(c, 'Em andamento', 'In progress'),
  },
  tr(c, 'Pausado', 'Paused'),
  number(s, 'type') == 0
      ? tr(c, 'Zerado', 'Finished')
      : tr(c, 'Concluído', 'Completed'),
  tr(c, 'Abandonado', 'Dropped'),
];
String repetitionLabel(BuildContext c, RecordData s) =>
    switch (number(s, 'type')) {
      0 => tr(c, 'Rejogadas', 'Replays'),
      3 || 4 => tr(c, 'Releituras', 'Rereads'),
      1 || 2 || 5 => tr(c, 'Reassistimentos', 'Rewatches'),
      _ => tr(c, 'Repetições', 'Repeats'),
    };
String stateLabel(BuildContext c, RecordData s, RecordData e) {
  if (e['repeating'] == true && number(e, 'state') == 1 && repeatable(s))
    return switch (number(s, 'type')) {
      0 => tr(c, 'Jogando novamente', 'Playing again'),
      3 || 4 => tr(c, 'Relendo', 'Rereading'),
      1 || 2 || 5 => tr(c, 'Reassistindo', 'Rewatching'),
      _ => tr(c, 'Em repetição', 'Repeating'),
    };
  return itemStates(c, s)[number(e, 'state').clamp(0, 4).toInt()];
}

class LibraryCover extends StatelessWidget {
  const LibraryCover({
    super.key,
    required this.data,
    required this.shelf,
    this.width = 66,
    this.height = 86,
    this.contain = true,
  });
  final RecordData data, shelf;
  final double width, height;
  final bool contain;
  @override
  Widget build(BuildContext context) {
    final fallback = Container(
      width: width,
      height: height,
      color: shelfColor(context, shelf).withValues(alpha: .12),
      alignment: Alignment.center,
      child: Icon(
        shelfIcon(shelf),
        color: shelfColor(context, shelf),
        size: 32,
      ),
    );
    final path = data['cover'];
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: path is String && path.isNotEmpty
          ? Image.file(
              File(path),
              width: width,
              height: height,
              fit: contain ? BoxFit.contain : BoxFit.cover,
              cacheWidth: contain
                  ? null
                  : width.isFinite
                  ? (width * 2.5).round()
                  : 480,
              errorBuilder: (_, _, _) => fallback,
            )
          : fallback,
    );
  }
}

class CollectionEditor extends StatefulWidget {
  const CollectionEditor({
    super.key,
    required this.initial,
    required this.available,
    required this.models,
    this.editing = false,
  });
  final RecordData initial;
  final List<RecordData> available, models;
  final bool editing;
  @override
  State<CollectionEditor> createState() => _CollectionEditorState();
}

class _CollectionEditorState extends State<CollectionEditor> {
  late RecordData draft;
  late List<RecordData> custom;
  final form = GlobalKey<FormState>();
  bool saveModel = false, picking = false;
  int revision = 0;
  String t(String pt, String en) => tr(context, pt, en);
  @override
  void initState() {
    super.initState();
    draft = copyRecord(widget.initial);
    custom = fields(draft);
  }

  void load(RecordData s) {
    setState(() {
      draft = copyRecord(s);
      draft['items'] = <RecordData>[];
      custom = fields(draft);
      revision++;
    });
  }

  Widget field(
    String key,
    String label, {
    bool required = false,
    String? initial,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      key: ValueKey('$revision/$key'),
      initialValue: initial ?? draft[key]?.toString() ?? '',
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      onChanged: (v) => draft[key] = v,
      validator: required
          ? (v) => v == null || v.trim().isEmpty
                ? t('Campo obrigatório', 'Required field')
                : null
          : null,
    ),
  );
  Future<void> finish() async {
    if (!form.currentState!.validate()) return;
    final name = (draft['title'] as String).trim();
    if (widget.available.any(
      (s) => (s['title'] as String).toLowerCase() == name.toLowerCase(),
    )) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t(
              'Já existe uma coleção com esse nome.',
              'A collection already has that name.',
            ),
          ),
        ),
      );
      return;
    }
    final names = custom
        .map((f) => f['name'].toString().trim())
        .where((x) => x.isNotEmpty)
        .toList();
    if (names.map((x) => x.toLowerCase()).toSet().length != names.length) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            t('Use nomes diferentes nos campos.', 'Use different field names.'),
          ),
        ),
      );
      return;
    }
    draft['title'] = name;
    draft['unit'] = isCount(draft)
        ? (draft['unit'] as String? ?? '').trim()
        : '';
    if (isRecord(draft)) draft['repeat'] = false;
    draft['fields'] = [
      for (final f in custom)
        if (f['name'].toString().trim().isNotEmpty)
          {'name': f['name'].toString().trim(), 'type': f['type']},
    ];
    if (saveModel &&
        widget.models.any(
          (s) => (s['title'] as String).toLowerCase() == name.toLowerCase(),
        )) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(t('Atualizar modelo?', 'Update template?')),
          content: Text(
            t(
              'Já existe um modelo com esse nome. Deseja substituí-lo?',
              'A template has this name. Replace it?',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(t('Cancelar', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(t('Atualizar', 'Update')),
            ),
          ],
        ),
      );
      if (ok != true || !mounted) return;
    }
    if (mounted)
      Navigator.pop(context, {'shelf': draft, 'saveModel': saveModel});
  }

  @override
  Widget build(BuildContext context) {
    final colors = [
      Theme.of(context).colorScheme.primary,
      Colors.lightBlue,
      Colors.pinkAccent,
      Colors.amber,
      Colors.deepPurpleAccent,
      Colors.teal,
    ];
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.editing
              ? t('Configurar coleção', 'Configure collection')
              : t('Criar coleção', 'Create collection'),
        ),
        actions: [
          TextButton(
            onPressed: picking ? null : finish,
            child: Text(t('Salvar', 'Save')),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Form(
              key: form,
              child: ListView(
                padding: const EdgeInsets.all(20),
                children: [
                  if (!widget.editing) ...[
                    OutlinedButton.icon(
                      icon: const Icon(Icons.layers_outlined),
                      label: Text(t('Usar um modelo', 'Use a template')),
                      onPressed: () async {
                        final model = await showModalBottomSheet<RecordData>(
                          context: context,
                          showDragHandle: true,
                          builder: (c) => SafeArea(
                            child: ListView(
                              shrinkWrap: true,
                              children: [
                                ListTile(
                                  leading: const Icon(Icons.add),
                                  title: Text(
                                    t('Criar do zero', 'Start from scratch'),
                                  ),
                                  onTap: () =>
                                      Navigator.pop(c, newShelf('', 11)),
                                ),
                                for (final model in widget.models)
                                  ListTile(
                                    leading: Icon(shelfIcon(model)),
                                    title: Text(model['title']),
                                    onTap: () => Navigator.pop(c, model),
                                  ),
                              ],
                            ),
                          ),
                        );
                        if (model != null && mounted) load(model);
                      },
                    ),
                    const SizedBox(height: 20),
                  ],
                  field(
                    'title',
                    t('Nome da coleção', 'Collection name'),
                    required: true,
                  ),
                  Card(
                    child: ListTile(
                      leading: LibraryCover(
                        data: draft,
                        shelf: draft,
                        width: 44,
                        height: 48,
                      ),
                      title: Text(
                        t(
                          'Imagem da coleção (opcional)',
                          'Collection image (optional)',
                        ),
                      ),
                      trailing: draft['cover'] == null
                          ? null
                          : IconButton(
                              tooltip: t('Remover imagem', 'Remove image'),
                              icon: const Icon(Icons.close),
                              onPressed: () =>
                                  setState(() => draft.remove('cover')),
                            ),
                      onTap: picking
                          ? null
                          : () async {
                              setState(() => picking = true);
                              try {
                                final path = await CoverStorage.store(
                                  folder: 'collections',
                                );
                                if (path != null) draft['cover'] = path;
                              } catch (_) {
                                if (mounted)
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(
                                        t(
                                          'Não foi possível abrir a imagem.',
                                          'Could not open image.',
                                        ),
                                      ),
                                    ),
                                  );
                              } finally {
                                if (mounted) setState(() => picking = false);
                              }
                            },
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    t('Ícone e cor', 'Icon and color'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (int i = 0; i < libraryIcons.length; i++)
                        ChoiceChip(
                          label: Icon(
                            libraryIcons[i],
                            color: shelfColor(context, draft),
                          ),
                          tooltip: tr(
                            context,
                            templates[i].$1,
                            templates[i].$2,
                          ),
                          selected: number(draft, 'type') == i,
                          onSelected: (_) => setState(() => draft['type'] = i),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final color in colors)
                        ChoiceChip(
                          label: CircleAvatar(
                            radius: 12,
                            backgroundColor: color,
                          ),
                          selected:
                              shelfColor(context, draft).toARGB32() ==
                              color.toARGB32(),
                          onSelected: (_) =>
                              setState(() => draft['color'] = color.toARGB32()),
                        ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Text(
                    t('Acompanhamento', 'Tracking'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  RadioGroup<String>(
                    groupValue: mode(draft),
                    onChanged: (v) {
                      if (v != null) setState(() => draft['mode'] = v);
                    },
                    child: Column(
                      children: [
                        for (final m in ['record', 'status', 'count'])
                          RadioListTile<String>(
                            contentPadding: EdgeInsets.zero,
                            value: m,
                            title: Text(modeLabel(context, m)),
                            subtitle: m == 'record'
                                ? Text(
                                    t(
                                      'Imagens e dados, sem metas ou progresso.',
                                      'Images and data, without progress.',
                                    ),
                                  )
                                : null,
                          ),
                      ],
                    ),
                  ),
                  if (isCount(draft))
                    field(
                      'unit',
                      t('Unidade de progresso', 'Progress unit'),
                      required: true,
                    ),
                  if (!isRecord(draft))
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(t('Permitir repetições', 'Allow repeats')),
                      value: repeatable(draft),
                      onChanged: (v) => setState(() => draft['repeat'] = v),
                    ),
                  const SizedBox(height: 12),
                  Text(
                    t('Visualização inicial', 'Initial layout'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'list',
                        label: Text(t('Lista', 'List')),
                        icon: const Icon(Icons.view_list_outlined),
                      ),
                      ButtonSegment(
                        value: 'grid',
                        label: Text(t('Grade', 'Grid')),
                        icon: const Icon(Icons.grid_view),
                      ),
                    ],
                    selected: {draft['layout'] as String? ?? 'list'},
                    onSelectionChanged: (v) =>
                        setState(() => draft['layout'] = v.single),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    t('Campos personalizados', 'Custom fields'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    t(
                      'Título, imagem e datas já estão disponíveis. Adicione somente os campos de que precisa.',
                      'Title, image and dates are included. Add only the fields you need.',
                    ),
                  ),
                  const SizedBox(height: 10),
                  for (final f in custom)
                    Padding(
                      key: ObjectKey(f),
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: TextFormField(
                              initialValue: f['name'],
                              decoration: InputDecoration(
                                labelText: t('Campo', 'Field'),
                                border: const OutlineInputBorder(),
                              ),
                              onChanged: (v) => f['name'] = v,
                            ),
                          ),
                          const SizedBox(width: 8),
                          DropdownButton<String>(
                            value: f['type'],
                            items: [
                              for (final typ in [
                                'text',
                                'number',
                                'date',
                                'url',
                              ])
                                DropdownMenuItem(
                                  value: typ,
                                  child: Text(switch (typ) {
                                    'number' => t('Número', 'Number'),
                                    'date' => t('Data', 'Date'),
                                    'url' => t('Link', 'Link'),
                                    _ => t('Texto', 'Text'),
                                  }),
                                ),
                            ],
                            onChanged: (v) => setState(() => f['type'] = v),
                          ),
                          IconButton(
                            tooltip: t('Remover campo', 'Remove field'),
                            onPressed: () => setState(() => custom.remove(f)),
                            icon: const Icon(Icons.close),
                          ),
                        ],
                      ),
                    ),
                  OutlinedButton.icon(
                    onPressed: () => setState(
                      () => custom.add({'name': '', 'type': 'text'}),
                    ),
                    icon: const Icon(Icons.add),
                    label: Text(t('Adicionar campo', 'Add field')),
                  ),
                  const SizedBox(height: 16),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      t('Salvar também como modelo', 'Also save as template'),
                    ),
                    subtitle: Text(
                      t(
                        'Reutilize esta estrutura em outras coleções.',
                        'Reuse this structure in other collections.',
                      ),
                    ),
                    value: saveModel,
                    onChanged: (v) => setState(() => saveModel = v),
                  ),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: picking ? null : finish,
                    child: Text(t('Salvar coleção', 'Save collection')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CollectionItemEditor extends StatefulWidget {
  const CollectionItemEditor({
    super.key,
    required this.initial,
    required this.shelf,
    this.isPart = false,
    this.isNew = false,
  });
  final RecordData initial, shelf;
  final bool isPart, isNew;
  @override
  State<CollectionItemEditor> createState() => _CollectionItemEditorState();
}

class _CollectionItemEditorState extends State<CollectionItemEditor> {
  late RecordData draft;
  final form = GlobalKey<FormState>();
  bool picking = false;
  late bool unlimited;
  late int selectedState;
  late String original;
  bool leaving = false;
  bool get dirty =>
      jsonEncode(draft) != original ||
      unlimited != (number(widget.initial, 'total') == 0);
  RecordData get effectiveShelf =>
      widget.isPart ? partShelf(widget.shelf, draft) : widget.shelf;
  bool get derived => !widget.isPart && hasParts(draft);
  bool get record => isRecord(effectiveShelf);
  bool get count => isCount(effectiveShelf);
  bool get repeats => repeatable(effectiveShelf);
  String t(String pt, String en) => tr(context, pt, en);
  @override
  void initState() {
    super.initState();
    draft = copyRecord(widget.initial);
    migrateItem(draft);
    unlimited = number(draft, 'total') == 0;
    selectedState = number(draft, 'state');
    original = jsonEncode(draft);
  }

  Widget textField(
    String k,
    String label, {
    String type = 'text',
    bool required = false,
    int lines = 1,
  }) => Padding(
    key: ValueKey(k),
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      initialValue: draft[k]?.toString() ?? '',
      maxLines: lines,
      keyboardType: type == 'number'
          ? const TextInputType.numberWithOptions(decimal: true, signed: true)
          : type == 'url'
          ? TextInputType.url
          : null,
      decoration: InputDecoration(
        labelText: label,
        border: const OutlineInputBorder(),
      ),
      validator: (v) {
        if (required && (v == null || v.trim().isEmpty))
          return t('Campo obrigatório', 'Required field');
        if (type == 'number' &&
            v != null &&
            v.trim().isNotEmpty &&
            num.tryParse(v) == null)
          return t('Confira o número', 'Check the number');
        if (k == 'total' && !unlimited) {
          final n = int.tryParse(v ?? '');
          if (n == null || n < 1 || n < number(draft, 'progress'))
            return t('Confira o total', 'Check total');
        }
        return null;
      },
      onChanged: (v) =>
          setState(() => draft[k] = k == 'total' ? int.tryParse(v) ?? 0 : v),
    ),
  );
  Widget dateField(String k, String label, {bool custom = false}) {
    final d = readDate(draft[k]);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ListTile(
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: Theme.of(context).colorScheme.outlineVariant),
        ),
        title: Text(label),
        subtitle: Text(
          d == null
              ? t('Sem data definida', 'No date set')
              : MaterialLocalizations.of(context).formatMediumDate(d),
        ),
        leading: const Icon(Icons.calendar_today_outlined),
        trailing: d == null
            ? null
            : IconButton(
                tooltip: t('Limpar data', 'Clear date'),
                icon: const Icon(Icons.close),
                onPressed: () => setState(() => draft.remove(k)),
              ),
        onTap: () async {
          final now = collectionToday, last = custom ? DateTime(2200) : now;
          final picked = await showDatePicker(
            context: context,
            firstDate: DateTime(1900),
            lastDate: last,
            initialDate:
                d == null || d.isAfter(last) || d.isBefore(DateTime(1900))
                ? now
                : d,
          );
          if (picked != null && mounted)
            setState(() {
              draft[k] = dateKey(picked);
              if (k == 'firstCompleted' && firstDate(widget.initial) == null) {
                selectedState = 3;
                draft['state'] = 3;
              }
            });
        },
      ),
    );
  }

  Future<void> close() async {
    if (leaving || picking) return;
    if (dirty) {
      final accepted = await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(t('Descartar alterações?', 'Discard changes?')),
          content: Text(
            t(
              'As alterações não salvas serão perdidas.',
              'Unsaved changes will be lost.',
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(t('Continuar editando', 'Keep editing')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(t('Descartar', 'Discard')),
            ),
          ],
        ),
      );
      if (accepted != true || !mounted) return;
    }
    leaving = true;
    Navigator.pop(context);
  }

  void error(String message) {
    final m = ScaffoldMessenger.of(context);
    m.clearSnackBars();
    m.showSnackBar(
      SnackBar(content: Text(message), persist: false, showCloseIcon: true),
    );
  }

  void changeStatus(int value) {
    try {
      setState(() {
        setItemState(draft, value);
        selectedState = value;
      });
    } catch (_) {
      error(t('Confira as datas.', 'Check the dates.'));
    }
  }

  void changeNumber(bool repeat, int value) {
    try {
      setState(() {
        if (repeat) {
          setRepeatCount(draft, value);
        } else {
          if (unlimited) draft['total'] = 0;
          setProgress(draft, value);
          selectedState = number(draft, 'state');
        }
      });
    } catch (_) {
      error(t('Confira o valor.', 'Check the value.'));
    }
  }

  Future<void> enterNumber(bool repeat) async {
    final current = repeat
        ? repeatDates(draft).length
        : number(draft, 'progress');
    int? value = current;
    final total = unlimited ? 0 : number(draft, 'total');
    final n = await showDialog<int>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) => AlertDialog(
          title: Text(
            repeat
                ? repetitionLabel(context, effectiveShelf)
                : t('Progresso', 'Progress'),
          ),
          content: TextFormField(
            initialValue: '$current',
            autofocus: true,
            keyboardType: TextInputType.number,
            decoration: InputDecoration(
              helperText: repeat
                  ? t('0 a 100.000', '0 to 100,000')
                  : total > 0
                  ? '0 – $total'
                  : null,
            ),
            onChanged: (v) => update(() => value = int.tryParse(v)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(t('Cancelar', 'Cancel')),
            ),
            FilledButton(
              onPressed:
                  value != null &&
                      value! >= 0 &&
                      (repeat
                          ? value! <= 100000
                          : total == 0 || value! <= total)
                  ? () => Navigator.pop(c, value)
                  : null,
              child: Text(t('OK', 'OK')),
            ),
          ],
        ),
      ),
    );
    if (n != null && mounted) changeNumber(repeat, n);
  }

  Widget counter(bool repeat) {
    final n = repeat ? repeatDates(draft).length : number(draft, 'progress');
    final total = unlimited ? 0 : number(draft, 'total');
    final enabled = !repeat || firstDate(draft) != null;
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            repeat
                ? repetitionLabel(context, effectiveShelf)
                : t('Progresso', 'Progress') +
                      ' · ' +
                      unitLabel(context, effectiveShelf),
            style: Theme.of(context).textTheme.titleSmall,
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 12,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              DecoratedBox(
                decoration: BoxDecoration(
                  border: Border.all(
                    color: Theme.of(context).colorScheme.outlineVariant,
                  ),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      tooltip: t('Diminuir', 'Decrease'),
                      onPressed: enabled && n > 0
                          ? () => changeNumber(repeat, n - 1)
                          : null,
                      icon: const Icon(Icons.remove),
                    ),
                    TextButton(
                      onPressed: enabled ? () => enterNumber(repeat) : null,
                      child: Text(
                        repeat ? '$n' : '$n / ${total == 0 ? '∞' : total}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    IconButton(
                      tooltip: t('Aumentar', 'Increase'),
                      onPressed:
                          enabled &&
                              (repeat ? n < 100000 : total == 0 || n < total)
                          ? () => changeNumber(repeat, n + 1)
                          : null,
                      icon: const Icon(Icons.add),
                    ),
                  ],
                ),
              ),
              if (repeat)
                OutlinedButton(
                  onPressed: enabled && draft['repeating'] != true
                      ? () async {
                          if (number(draft, 'progress') > 0 &&
                              number(draft, 'state') != 3) {
                            final ok = await showDialog<bool>(
                              context: context,
                              builder: (c) => AlertDialog(
                                title: Text(
                                  t('Reiniciar progresso?', 'Reset progress?'),
                                ),
                                actions: [
                                  TextButton(
                                    onPressed: () => Navigator.pop(c, false),
                                    child: Text(t('Cancelar', 'Cancel')),
                                  ),
                                  FilledButton(
                                    onPressed: () => Navigator.pop(c, true),
                                    child: Text(t('Começar', 'Start')),
                                  ),
                                ],
                              ),
                            );
                            if (ok != true || !mounted) return;
                          }
                          setState(() {
                            if (startRepeat(draft)) selectedState = 1;
                          });
                        }
                      : null,
                  child: Text(
                    draft['repeating'] == true
                        ? t('Em repetição', 'Repeating')
                        : t('Começar', 'Start'),
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget imageField(String key, String label) => Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Row(
      children: [
        LibraryCover(
          data: {'cover': draft[key]},
          shelf: effectiveShelf,
          width: 76,
          height: 92,
          contain: true,
        ),
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.titleSmall),
              Wrap(
                spacing: 8,
                children: [
                  OutlinedButton.icon(
                    onPressed: picking
                        ? null
                        : () async {
                            setState(() => picking = true);
                            try {
                              final path = await CoverStorage.store(
                                folder: 'collections',
                              );
                              if (path != null && mounted)
                                setState(() => draft[key] = path);
                            } catch (_) {
                              if (mounted)
                                error(
                                  t(
                                    'Não foi possível abrir a imagem',
                                    'Could not open image',
                                  ),
                                );
                            } finally {
                              if (mounted) setState(() => picking = false);
                            }
                          },
                    icon: const Icon(Icons.image_outlined),
                    label: Text(t('Alterar imagem', 'Change image')),
                  ),
                  if (draft[key] != null)
                    TextButton(
                      onPressed: () => setState(() => draft.remove(key)),
                      child: Text(t('Remover', 'Remove')),
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    ),
  );
  void finish() {
    if (!form.currentState!.validate()) return;
    if ((draft['title'] ?? '').toString().trim().isEmpty) {
      error(t('Informe um nome.', 'Enter a name.'));
      return;
    }
    if (count &&
        !derived &&
        !unlimited &&
        (number(draft, 'total') < 1 ||
            number(draft, 'total') < number(draft, 'progress'))) {
      error(t('Confira o total.', 'Check total.'));
      return;
    }
    draft['title'] = (draft['title'] as String).trim();
    if (widget.isPart) {
      draft['kind'] = (draft['kind'] ?? '').toString().trim();
      draft['unit'] = partUnit(draft).trim();
    }
    if (!record && !derived) {
      draft['total'] = count && !unlimited ? number(draft, 'total') : 0;
      final start = startDate(draft), end = firstDate(draft);
      if (start != null && end != null && end.compareTo(start) < 0 ||
          end == null && repeatDates(draft).isNotEmpty) {
        error(
          t(
            'Confira a ordem das datas e a primeira conclusão.',
            'Check the date order and first completion.',
          ),
        );
        return;
      }
      try {
        setItemState(
          draft,
          selectedState,
          date: end ?? dateKey(collectionToday),
        );
        if (count &&
            number(draft, 'total') > 0 &&
            number(draft, 'progress') == number(draft, 'total') &&
            selectedState == 1)
          setItemState(draft, 3);
      } catch (_) {
        error(t('Confira as datas.', 'Check the dates.'));
        return;
      }
    }
    leaving = true;
    Navigator.pop(context, draft);
  }

  @override
  Widget build(BuildContext context) {
    final s = effectiveShelf;
    final extras = widget.isPart ? <RecordData>[] : fields(s);
    if (!widget.isPart) {
      final names = extras.map((f) => f['name']).toSet();
      for (final k in draft.keys.where((k) => k.startsWith('extra:'))) {
        if (!names.contains(k.substring(6)))
          extras.add({'name': k.substring(6), 'type': 'text'});
      }
    }
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !leaving) close();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: t('Cancelar', 'Cancel'),
            onPressed: close,
            icon: const Icon(Icons.close),
          ),
          title: Text(
            widget.isPart
                ? (widget.isNew
                      ? t('Adicionar parte', 'Add part')
                      : t('Editar parte', 'Edit part'))
                : widget.isNew
                ? t('Novo item', 'New item')
                : t('Editar item', 'Edit item'),
          ),
        ),
        body: SafeArea(
          bottom: false,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Form(
                key: form,
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    imageField(
                      'cover',
                      t('Imagem de capa (opcional)', 'Cover image (optional)'),
                    ),
                    if (!widget.isPart)
                      imageField(
                        'banner',
                        t(
                          'Imagem de fundo (opcional)',
                          'Background image (optional)',
                        ),
                      ),
                    const Divider(height: 30),
                    textField('title', t('Nome', 'Name'), required: true),
                    if (widget.isPart) ...[
                      textField(
                        'kind',
                        t(
                          'Tipo (ex.: Temporada, Volume, DLC)',
                          'Type (e.g. Season, Volume, DLC)',
                        ),
                      ),
                      textField(
                        'unit',
                        t(
                          'Unidade (vazio = por situação)',
                          'Unit (empty = by status)',
                        ),
                      ),
                    ],
                    if (!record) ...[
                      if (!derived) ...[
                        DropdownButtonFormField<int>(
                          key: ValueKey(selectedState),
                          initialValue: selectedState,
                          decoration: InputDecoration(
                            labelText: t('Situação', 'Status'),
                            border: const OutlineInputBorder(),
                          ),
                          items: [
                            for (int i = 0; i < 5; i++)
                              DropdownMenuItem(
                                value: i,
                                child: Text(itemStates(context, s)[i]),
                              ),
                          ],
                          onChanged: (v) => changeStatus(v!),
                        ),
                        const SizedBox(height: 20),
                        if (count) ...[
                          counter(false),
                          SwitchListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(
                              t('Sem total definido (∞)', 'Unknown total (∞)'),
                            ),
                            value: unlimited,
                            onChanged: (v) => setState(() {
                              unlimited = v;
                              if (v)
                                draft['total'] = 0;
                              else
                                draft['total'] = number(draft, 'progress') > 0
                                    ? number(draft, 'progress')
                                    : 1;
                            }),
                          ),
                          if (!unlimited)
                            textField(
                              'total',
                              t('Total', 'Total') +
                                  ' · ' +
                                  unitLabel(context, s),
                              type: 'number',
                              required: true,
                            ),
                        ],
                        if (repeats) counter(true),
                        const Divider(height: 26),
                        dateField('started', t('Começou', 'Started')),
                        dateField(
                          'firstCompleted',
                          t('Primeira conclusão', 'First completion'),
                        ),
                      ] else
                        Text(
                          t(
                            'Situação e progresso calculados pelas partes.',
                            'Status and progress calculated from parts.',
                          ),
                        ),
                    ] else
                      dateField(
                        'recordDate',
                        t('Data (opcional)', 'Date (optional)'),
                      ),
                    for (final f in extras)
                      if (f['type'] == 'date')
                        dateField('extra:${f['name']}', f['name'], custom: true)
                      else
                        textField(
                          'extra:${f['name']}',
                          f['name'],
                          type: f['type'] ?? 'text',
                        ),
                    if (!widget.isPart &&
                        number(s, 'type') == 0 &&
                        draft['platform'] != null)
                      textField('platform', t('Plataforma', 'Platform')),
                    const Divider(height: 26),
                    textField(
                      'description',
                      t('Descrição (opcional)', 'Description (optional)'),
                      lines: 4,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        bottomNavigationBar: SafeArea(
          child: Center(
            heightFactor: 1,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 12),
                child: FilledButton.icon(
                  onPressed: picking || !dirty ? null : finish,
                  icon: const Icon(Icons.save_outlined),
                  label: Text(t('Salvar alterações', 'Save changes')),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
