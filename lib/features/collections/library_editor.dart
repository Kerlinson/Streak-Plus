import 'dart:io';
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
    this.contain = false,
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
  });
  final RecordData initial, shelf;
  @override
  State<CollectionItemEditor> createState() => _CollectionItemEditorState();
}

class _CollectionItemEditorState extends State<CollectionItemEditor> {
  late RecordData draft;
  final form = GlobalKey<FormState>();
  bool picking = false;
  late bool unlimited;
  late int selectedState;
  String t(String pt, String en) => tr(context, pt, en);
  @override
  void initState() {
    super.initState();
    draft = copyRecord(widget.initial);
    migrateItem(draft);
    unlimited = number(draft, 'total') == 0;
    selectedState = number(draft, 'state');
  }

  Widget textField(
    String k,
    String label, {
    String type = 'text',
    bool required = false,
  }) => Padding(
    padding: const EdgeInsets.only(bottom: 16),
    child: TextFormField(
      initialValue: draft[k]?.toString() ?? '',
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
      onChanged: (v) => draft[k] = k == 'total' ? int.tryParse(v) ?? 0 : v,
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
              if (k == 'firstCompleted' && firstDate(widget.initial) == null)
                selectedState = 3;
            });
        },
      ),
    );
  }

  void finish() {
    if (!form.currentState!.validate()) return;
    draft['title'] = (draft['title'] as String).trim();
    if (!isRecord(widget.shelf)) {
      draft['total'] = isCount(widget.shelf) && !unlimited
          ? number(draft, 'total')
          : 0;
      final start = startDate(draft), end = firstDate(draft);
      if (start != null && end != null && end.compareTo(start) < 0 ||
          firstDate(widget.initial) != null &&
              end == null &&
              repeatDates(draft).isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t(
                'Confira a ordem das datas e a primeira conclusão.',
                'Check the dates and first completion.',
              ),
            ),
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
        if (isCount(widget.shelf) &&
            number(draft, 'total') > 0 &&
            number(draft, 'progress') == number(draft, 'total') &&
            selectedState == 1 &&
            draft['repeating'] != true)
          setItemState(draft, 3);
      } catch (_) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(t('Confira as datas.', 'Check the dates.'))),
        );
        return;
      }
    }
    Navigator.pop(context, draft);
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.shelf;
    final extras = fields(s);
    final names = extras.map((f) => f['name']).toSet();
    for (final k in draft.keys.where((k) => k.startsWith('extra:'))) {
      if (!names.contains(k.substring(6)))
        extras.add({'name': k.substring(6), 'type': 'text'});
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Editar entrada', 'Edit entry')),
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
                  textField('title', t('Título', 'Title'), required: true),
                  if (!isRecord(s)) ...[
                    DropdownButtonFormField<int>(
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
                      onChanged: (v) => setState(() => selectedState = v!),
                    ),
                    const SizedBox(height: 12),
                    if (isCount(s)) ...[
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: Text(
                          t('Sem total definido (∞)', 'Unknown total (∞)'),
                        ),
                        value: unlimited,
                        onChanged: (v) => setState(() => unlimited = v),
                      ),
                      if (!unlimited)
                        textField(
                          'total',
                          t('Total', 'Total') + ' · ' + unitLabel(context, s),
                          type: 'number',
                          required: true,
                        ),
                    ],
                    dateField('started', t('Começou', 'Started')),
                    dateField(
                      'firstCompleted',
                      repeatable(s)
                          ? t('Primeira conclusão', 'First completion')
                          : t('Finalizou', 'Finished'),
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
                  if (number(s, 'type') == 0 && draft['platform'] != null)
                    textField('platform', t('Plataforma', 'Platform')),
                  Card(
                    child: ListTile(
                      leading: LibraryCover(
                        data: draft,
                        shelf: s,
                        width: 44,
                        height: 54,
                      ),
                      title: Text(t('Imagem (opcional)', 'Image (optional)')),
                      trailing: draft['cover'] == null
                          ? null
                          : IconButton(
                              icon: const Icon(Icons.close),
                              tooltip: t('Remover imagem', 'Remove image'),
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
                                          'Não foi possível abrir a imagem',
                                          'Could not open image',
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
                  FilledButton(
                    onPressed: picking ? null : finish,
                    child: Text(t('Salvar', 'Save')),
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
