import 'dart:convert';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/core/utils/cover_storage.dart';
import 'package:streak/core/widgets/streak_filter.dart';
import 'library.dart';

String _t(BuildContext c, String pt, String en) =>
    Localizations.localeOf(c).languageCode == 'pt' ? pt : en;
const _icons = [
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
];

class CollectionsLink extends StatelessWidget {
  const CollectionsLink({super.key});
  @override
  Widget build(BuildContext context) => Card(
    child: ListTile(
      leading: Icon(
        Icons.collections_bookmark_outlined,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(_t(context, 'Coleções', 'Collections')),
      trailing: const Icon(Icons.chevron_right),
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute<void>(builder: (_) => const LibraryPage()),
      ),
    ),
  );
}

class LibraryPage extends StatefulWidget {
  const LibraryPage({super.key});
  @override
  State<LibraryPage> createState() => _LibraryPageState();
}

class _LibraryPageState extends State<LibraryPage> {
  late List<RecordData> shelves;
  RecordData? shelf, item;
  bool busy = false, grid = false, trash = false;
  String query = '';
  int filter = -1;
  String t(String pt, String en) => _t(context, pt, en);
  List<RecordData> get entries => rows(shelf!, 'items');
  List<String> get states => [
    t('Desejados', 'Wishlist'),
    t('Em andamento', 'In progress'),
    t('Pausados', 'Paused'),
    t('Concluídos', 'Completed'),
    t('Abandonados', 'Dropped'),
  ];
  String unit(RecordData s) => switch (s['unit']) {
    'p' => t('páginas', 'pages'),
    'ep' => t('episódios', 'episodes'),
    'ch' => t('capítulos', 'chapters'),
    'lesson' => t('aulas', 'lessons'),
    _ => s['unit'],
  };
  String template(int i) => t(templates[i].$1, templates[i].$2);
  @override
  void initState() {
    super.initState();
    shelves =
        (jsonDecode(jsonEncode(LocalStore.setting<List>(libraryKey, const [])))
                as List)
            .cast<RecordData>();
  }

  Future<void> save() async {
    if (!mounted) return;
    setState(() => busy = true);
    try {
      await LocalStore.writeSetting(
        libraryKey,
        jsonDecode(jsonEncode(shelves)),
      );
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              t('Falha ao salvar. Tente novamente.', 'Save failed. Try again.'),
            ),
            action: SnackBarAction(label: t('Salvar', 'Save'), onPressed: save),
          ),
        );
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  void back() {
    if (item == null && shelf == null) {
      Navigator.pop(context);
      return;
    }
    setState(() {
      if (item != null) {
        item = null;
        return;
      }
      shelf = null;
      filter = -1;
      query = '';
      trash = false;
    });
  }

  Future<void> create() async {
    final type = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            ListTile(
              title: Text(
                t('Criar coleção', 'New collection'),
                style: Theme.of(c).textTheme.titleLarge,
              ),
            ),
            for (int i = 0; i < templates.length; i++)
              ListTile(
                leading: Icon(_icons[i]),
                title: Text(template(i)),
                onTap: () => Navigator.pop(c, i),
              ),
          ],
        ),
      ),
    );
    if (type != null && mounted)
      await edit(
        true,
        newShelf(type == templates.length - 1 ? '' : template(type), type),
        true,
      );
  }

  Future<void> edit(bool group, RecordData original, bool fresh) async {
    final d = jsonDecode(jsonEncode(original)) as RecordData;
    final key = GlobalKey<FormState>();
    bool picking = false;
    final ok = await Navigator.push<bool>(
      context,
      MaterialPageRoute(
        builder: (c) => StatefulBuilder(
          builder: (c, update) {
            Widget field(
              String k,
              String label, {
              bool numeric = false,
              int lines = 1,
            }) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: TextFormField(
                initialValue: d[k]?.toString() ?? '',
                maxLines: lines,
                decoration: InputDecoration(
                  labelText: label,
                  border: const OutlineInputBorder(),
                ),
                keyboardType: numeric ? TextInputType.number : null,
                validator: (v) {
                  final value = v?.trim() ?? '';
                  if (k == 'title' && value.isEmpty)
                    return t('Digite o título', 'Enter a title');
                  if (numeric && value.isNotEmpty) {
                    final n = int.tryParse(value);
                    if (n == null ||
                        n < 0 ||
                        k == 'rating' && n > 10 ||
                        k == 'total' && n > 0 && n < number(d, 'progress'))
                      return t('Confira o valor', 'Check the value');
                  }
                  return null;
                },
                onSaved: (v) {
                  d[k] = numeric ? int.tryParse(v ?? '') : v?.trim();
                },
              ),
            );
            return Scaffold(
              appBar: AppBar(
                title: Text(
                  group ? t('Coleção', 'Collection') : t('Item', 'Item'),
                ),
                actions: [
                  TextButton(
                    onPressed: picking
                        ? null
                        : () {
                            if (!key.currentState!.validate()) return;
                            key.currentState!.save();
                            Navigator.pop(c, true);
                          },
                    child: Text(t('Salvar', 'Save')),
                  ),
                ],
              ),
              body: SafeArea(
                child: Form(
                  key: key,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      field('title', t('Título', 'Title')),
                      if (group) ...[
                        field(
                          'unit',
                          t(
                            'Unidade de progresso (opcional)',
                            'Progress unit (optional)',
                          ),
                        ),
                        field(
                          'extra',
                          t(
                            'Campos adicionais separados por vírgula',
                            'Extra fields separated by commas',
                          ),
                          lines: 2,
                        ),
                      ] else ...[
                        if (unit(shelf!).isNotEmpty)
                          field(
                            'total',
                            t(
                                  'Total (0 se desconhecido)',
                                  'Total (0 if unknown)',
                                ) +
                                ' · ' +
                                unit(shelf!),
                            numeric: true,
                          ),
                        if (shelf!['type'] == 0)
                          field('platform', t('Plataforma', 'Platform')),
                        field(
                          'rating',
                          t('Nota de 0 a 10', 'Rating from 0 to 10'),
                          numeric: true,
                        ),
                        field('tags', t('Etiquetas', 'Tags')),
                        for (final k in (shelf!['fields'] as List))
                          field('extra:$k', k),
                      ],
                      field(
                        'notes',
                        t('Notas pessoais', 'Personal notes'),
                        lines: 3,
                      ),
                      ListTile(
                        leading: cover(d, number(group ? d : shelf!, 'type')),
                        title: Text(t('Escolher capa', 'Choose cover')),
                        trailing: d['cover'] == null
                            ? null
                            : IconButton(
                                tooltip: t('Remover capa', 'Remove cover'),
                                icon: const Icon(Icons.close),
                                onPressed: () =>
                                    update(() => d.remove('cover')),
                              ),
                        onTap: picking
                            ? null
                            : () async {
                                update(() => picking = true);
                                try {
                                  final path = await CoverStorage.store(
                                    folder: 'collections',
                                  );
                                  if (path != null) d['cover'] = path;
                                } catch (_) {
                                  if (c.mounted)
                                    ScaffoldMessenger.of(c).showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          t(
                                            'Não foi possível abrir a imagem',
                                            'Could not load image',
                                          ),
                                        ),
                                      ),
                                    );
                                } finally {
                                  if (c.mounted) update(() => picking = false);
                                }
                              },
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
    if (ok != true || !mounted) return;
    if (group) {
      d['fields'] = (d['extra'] as String)
          .split(',')
          .map((x) => x.trim())
          .where((x) => x.isNotEmpty)
          .toSet()
          .toList();
    }
    original
      ..clear()
      ..addAll(d);
    if (fresh) {
      if (group) {
        shelves.add(original);
        shelf = original;
      } else {
        entries.add(original);
        item = original;
        filter = -1;
        query = '';
      }
    }
    await save();
  }

  Widget cover(RecordData d, int type) {
    final String? path = d['cover'];
    final fallback = Icon(
      _icons[type],
      size: 30,
      color: Theme.of(context).colorScheme.primary,
    );
    if (path == null) return fallback;
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Image.file(
        File(path),
        width: 46,
        height: 54,
        cacheWidth: 140,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => fallback,
      ),
    );
  }

  Future<void> log() async {
    final e = item!;
    final u = unit(shelf!);
    final total = number(e, 'total');
    final before = number(e, 'progress');
    var progress = before.toString(), minutes = '', day = AppClock.today();
    bool finish = false;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) {
          final n = int.tryParse(progress) ?? -1;
          final m = minutes.isEmpty ? 0 : int.tryParse(minutes) ?? -1;
          final valid =
              n >= 0 &&
              m >= 0 &&
              (total == 0 || n <= total) &&
              (n != before || m > 0 || finish);
          return AlertDialog(
            title: Text(t('Registrar atividade', 'Log activity')),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextButton(
                    onPressed: () async {
                      final picked = await showDatePicker(
                        context: c,
                        firstDate: DateTime(1900),
                        initialDate: day,
                        lastDate: AppClock.today(),
                      );
                      if (c.mounted && picked != null)
                        update(() => day = picked);
                    },
                    child: Text(
                      MaterialLocalizations.of(c).formatMediumDate(day),
                    ),
                  ),
                  if (u.isNotEmpty)
                    TextFormField(
                      initialValue: progress,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: t('Progresso atual', 'Current progress'),
                        suffixText: total == 0 ? u : '/ $total $u',
                      ),
                      onChanged: (v) => update(() => progress = v),
                    ),
                  TextField(
                    keyboardType: TextInputType.number,
                    decoration: InputDecoration(
                      labelText: t('Minutos desta sessão', 'Session minutes'),
                    ),
                    onChanged: (v) => update(() => minutes = v),
                  ),
                  CheckboxListTile(
                    contentPadding: EdgeInsets.zero,
                    value: finish || total > 0 && n == total,
                    title: Text(t('Concluir', 'Finish')),
                    onChanged: (v) => update(() => finish = v!),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(c),
                child: Text(t('Cancelar', 'Cancel')),
              ),
              FilledButton(
                onPressed: valid ? () => Navigator.pop(c, true) : null,
                child: Text(t('Salvar', 'Save')),
              ),
            ],
          );
        },
      ),
    );
    if (ok != true || !mounted) return;
    logSession(
      e,
      date: day.dayKey,
      minutes: int.tryParse(minutes) ?? 0,
      progress: int.parse(progress),
      finish: finish,
    );
    filter = -1;
    await save();
  }

  String duration(int m) => '${m ~/ 60}h ${m % 60}min';
  void stats() {
    final data = item != null
        ? [item!]
        : shelf != null
        ? entries.where((e) => e['trash'] != true).toList()
        : shelves
              .where((s) => s['trash'] != true)
              .expand((s) => rows(s, 'items'))
              .where((e) => e['trash'] != true)
              .toList();
    int days = 0;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => StatefulBuilder(
        builder: (c, update) {
          final st = CollectionStats(
            data,
            since: days == 0 ? null : AppClock.today().addDays(1 - days),
          );
          final dates = st.daily.keys.toList()..sort();
          return SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  t('Estatísticas', 'Statistics'),
                  style: Theme.of(c).textTheme.headlineSmall,
                ),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final n in [7, 30, 365, 0])
                      StreakFilter(
                        label: Text(n == 0 ? t('Tudo', 'All') : '$n d'),
                        selected: days == n,
                        onSelected: (_) => update(() => days = n),
                      ),
                  ],
                ),
                for (final (label, value) in [
                  (t('Tempo registrado', 'Logged time'), duration(st.minutes)),
                  (t('Sessões', 'Sessions'), st.sessions),
                  (t('Dias ativos', 'Active days'), dates.length),
                  (t('Itens concluídos', 'Distinct completions'), st.distinct),
                  (t('Conclusões totais', 'All completions'), st.finishes),
                  (t('Repetições', 'Replays'), st.replays),
                ])
                  ListTile(title: Text(label), trailing: Text('$value')),
                if (dates.isNotEmpty)
                  Text(
                    t('Sessões por dia', 'Sessions by day'),
                    style: Theme.of(c).textTheme.titleMedium,
                  ),
                for (final day in dates.reversed.take(30))
                  ListTile(
                    title: Text(day),
                    subtitle: LinearProgressIndicator(
                      value: st.daily[day]! / st.sessions,
                    ),
                    trailing: Text('${st.daily[day]}'),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget detail(RecordData e) {
    final st = CollectionStats([e]);
    final u = unit(shelf!);
    final total = number(e, 'total'), progress = number(e, 'progress');
    final logs = rows(e, 'logs');
    final done = e['state'] == 3;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: cover(e, shelf!['type']),
                  title: Text(e['title']),
                  subtitle: Text(states[e['state']]),
                ),
                Text(
                  duration(st.minutes),
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                Text('${st.finishes} ' + t('conclusões', 'completions')),
                if (u.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  if (total > 0)
                    LinearProgressIndicator(
                      value: (progress / total).clamp(0.0, 1.0),
                    ),
                  Text(total > 0 ? '$progress / $total $u' : '$progress $u'),
                ],
                const SizedBox(height: 12),
                FilledButton.icon(
                  onPressed: done
                      ? () async {
                          restart(e);
                          filter = -1;
                          await save();
                        }
                      : log,
                  icon: Icon(done ? Icons.replay : Icons.add),
                  label: Text(
                    done
                        ? t('Começar novamente', 'Start again')
                        : t('Registrar atividade', 'Log activity'),
                  ),
                ),
                if (!done)
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    alignment: WrapAlignment.center,
                    children: [
                      for (final i in [0, 1, 2, 4])
                        StreakFilter(
                          selected: e['state'] == i,
                          label: Text(states[i]),
                          onSelected: (_) async {
                            e['state'] = i;
                            filter = -1;
                            await save();
                          },
                        ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        for (final (k, label) in [
          ('rating', t('Nota', 'Rating')),
          ('tags', t('Etiquetas', 'Tags')),
          ('platform', t('Plataforma', 'Platform')),
          for (final f in shelf!['fields'] as List) ('extra:$f', f.toString()),
          ('notes', t('Notas', 'Notes')),
        ])
          if (e[k] != null && e[k] != '')
            ListTile(title: Text(label), subtitle: Text('${e[k]}')),
        ListTile(
          title: Text(t('Histórico', 'History')),
          trailing: logs.isEmpty
              ? null
              : TextButton(
                  onPressed: () async {
                    undoLog(e);
                    filter = -1;
                    await save();
                  },
                  child: Text(t('Desfazer último', 'Undo last')),
                ),
        ),
        for (final l in logs.reversed)
          ListTile(
            leading: Icon(
              l['done'] ? Icons.check_circle_outline : Icons.schedule,
            ),
            title: Text(l['date']),
            subtitle: Text(
              duration(l['minutes']) + (u.isEmpty ? '' : ' · ${l["after"]} $u'),
            ),
          ),
      ],
    );
  }

  Widget browse() {
    final top = shelf == null;
    final data = (top ? shelves : entries)
        .where(
          (e) =>
              (e['trash'] == true) == trash &&
              (filter < 0 || e['state'] == filter) &&
              [
                e['title'],
                e['tags'],
                e['platform'],
              ].join(' ').toLowerCase().contains(query),
        )
        .toList();
    Widget tile(RecordData e) {
      final type = number(top ? e : shelf!, 'type');
      final subtitle = top
          ? '${rows(e, "items").where((i) => i["trash"] != true).length} ' +
                t('itens', 'items')
          : states[e['state']];
      void open() => setState(() {
        if (top) {
          shelf = e;
          query = '';
          trash = false;
        } else {
          item = e;
        }
      });
      return Card(
        clipBehavior: Clip.antiAlias,
        child: grid && !trash
            ? InkWell(
                onTap: open,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    cover(e, type),
                    const SizedBox(height: 10),
                    Text(
                      e['title'],
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                  ],
                ),
              )
            : ListTile(
                leading: cover(e, type),
                title: Text(e['title']),
                subtitle: Text(subtitle),
                onTap: trash ? null : open,
                trailing: trash
                    ? TextButton(
                        onPressed: () async {
                          e.remove('trash');
                          await save();
                        },
                        child: Text(t('Restaurar', 'Restore')),
                      )
                    : const Icon(Icons.chevron_right),
              ),
      );
    }

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
          child: TextField(
            key: ValueKey(top),
            onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
            decoration: InputDecoration(
              prefixIcon: const Icon(Icons.search),
              hintText: t('Pesquisar', 'Search'),
            ),
          ),
        ),
        if (!top && !trash)
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                for (int i = -1; i < states.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: StreakFilter(
                      label: Text(i < 0 ? t('Todos', 'All') : states[i]),
                      selected: i == filter,
                      onSelected: (_) => setState(() => filter = i),
                    ),
                  ),
              ],
            ),
          ),
        if (trash) Text(t('Lixeira', 'Trash')),
        Expanded(
          child: data.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(
                      top && shelves.isEmpty && !trash
                          ? t(
                              'Toque em + para escolher um modelo ou criar sua coleção.',
                              'Tap + to select a template or create your own collection.',
                            )
                          : t('Nenhum resultado', 'No results'),
                      textAlign: TextAlign.center,
                    ),
                  ),
                )
              : grid && !trash
              ? GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 100),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    mainAxisExtent:
                        100 + MediaQuery.textScalerOf(context).scale(70),
                  ),
                  itemCount: data.length,
                  itemBuilder: (_, i) => tile(data[i]),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 4, 12, 100),
                  itemCount: data.length,
                  itemBuilder: (_, i) => tile(data[i]),
                ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = item ?? shelf;
    return PopScope(
      canPop: active == null && !busy,
      onPopInvokedWithResult: (pop, _) {
        if (!pop && !busy) back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: busy ? null : back),
          title: Text(active?['title'] ?? t('Coleções', 'Collections')),
          actions: [
            IconButton(
              tooltip: t('Estatísticas', 'Statistics'),
              icon: const Icon(Icons.bar_chart),
              onPressed: stats,
            ),
            PopupMenuButton<int>(
              enabled: !busy,
              onSelected: (i) async {
                if (i == 0) setState(() => grid = !grid);
                if (i == 1)
                  setState(() {
                    trash = !trash;
                    filter = -1;
                  });
                if (i == 2) await edit(item == null, active!, false);
                if (i == 3) {
                  active!['trash'] = true;
                  back();
                  await save();
                }
              },
              itemBuilder: (_) => [
                if (item == null)
                  PopupMenuItem(
                    value: 0,
                    child: Text(grid ? t('Lista', 'List') : t('Grade', 'Grid')),
                  ),
                if (item == null)
                  PopupMenuItem(
                    value: 1,
                    child: Text(
                      trash
                          ? t('Voltar à lista', 'Back to list')
                          : t('Lixeira', 'Trash'),
                    ),
                  ),
                if (active != null) ...[
                  PopupMenuItem(value: 2, child: Text(t('Editar', 'Edit'))),
                  PopupMenuItem(
                    value: 3,
                    child: Text(t('Mover para a lixeira', 'Move to trash')),
                  ),
                ],
              ],
            ),
          ],
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: busy,
            child: item != null ? detail(item!) : browse(),
          ),
        ),
        floatingActionButton: item != null || trash
            ? null
            : FloatingActionButton(
                tooltip: t('Adicionar', 'Add'),
                onPressed: busy
                    ? null
                    : shelf == null
                    ? create
                    : () => edit(false, {
                        'title': '',
                        'state': 0,
                        'logs': [],
                        'total': shelf!['unit'] == '%' ? 100 : null,
                      }, true),
                child: const Icon(Icons.add),
              ),
      ),
    );
  }
}
