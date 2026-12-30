import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/widgets/streak_filter.dart';
import 'package:streak/features/statistics/widgets/year_heatmap.dart';
import 'package:streak/features/statistics/widgets/stat_kit.dart';
import 'library.dart';
import 'library_editor.dart';

class CollectionsLink extends StatelessWidget {
  const CollectionsLink({super.key});
  @override
  Widget build(BuildContext context) => Card(
    margin: const EdgeInsets.only(bottom: 12),
    child: ListTile(
      leading: Icon(
        Icons.collections_bookmark_outlined,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(tr(context, 'Coleções', 'Collections')),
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
  late List<RecordData> shelves, models;
  RecordData? shelf, item;
  bool busy = false,
      grid = false,
      trash = false,
      managing = false,
      selecting = false,
      allItems = false;
  final selected = <RecordData>{};
  int filter = -1;
  int? year;
  String query = '';
  String t(String pt, String en) => tr(context, pt, en);
  List<RecordData> decode(Object? data) =>
      (jsonDecode(jsonEncode(data)) as List).cast<RecordData>();
  @override
  void initState() {
    super.initState();
    shelves = decode(LocalStore.setting<List>(libraryKey, const []));
    for (final s in shelves) migrateShelf(s);
    models = decode(
      LocalStore.setting<List>(templatesKey, [
        for (int i = 0; i < templates.length; i++)
          if (i != 11) shelfTemplate(newShelf(tName(i), i)),
      ]),
    );
  }

  // initState cannot depend on Localizations. Localize defaults once in didChangeDependencies.
  String tName(int i) => templates[i].$1;
  bool localized = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!localized) {
      localized = true;
      if (LocalStore.setting<List?>(templatesKey, null) == null) {
        models = [
          for (int i = 0; i < templates.length; i++)
            if (i != 11)
              shelfTemplate(newShelf(t(templates[i].$1, templates[i].$2), i)),
        ];
        if (Localizations.localeOf(context).languageCode != 'pt') {
          for (final m in models) {
            m['fields'] = fields(m)
                .map(
                  (f) => {
                    ...f,
                    'name': switch (f['name']) {
                      'Autor' => 'Author',
                      'Instituição' => 'Institution',
                      'Carga horária' => 'Course hours',
                      'Técnica' => 'Technique',
                      _ => f['name'],
                    },
                  },
                )
                .toList();
          }
        }
      }
    }
  }

  Future<void> save({String? undo, String? message}) async {
    if (!mounted) return;
    setState(() => busy = true);
    try {
      await LocalStore.writeSetting(
        libraryKey,
        jsonDecode(jsonEncode(shelves)),
      );
      await LocalStore.writeSetting(
        templatesKey,
        jsonDecode(jsonEncode(models)),
      );
      if (mounted && message != null) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Text(message),
            persist: false,
            duration: const Duration(seconds: 4),
            showCloseIcon: true,
            action: undo == null
                ? null
                : SnackBarAction(
                    label: t('Desfazer', 'Undo'),
                    onPressed: () async {
                      if (busy) return;
                      final data = jsonDecode(undo) as Map;
                      setState(() {
                        shelves = (data['shelves'] as List).cast<RecordData>();
                        models = (data['models'] as List).cast<RecordData>();
                        resetNavigation();
                      });
                      await save();
                    },
                  ),
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        final messenger = ScaffoldMessenger.of(context);
        messenger.clearSnackBars();
        messenger.showSnackBar(
          SnackBar(
            content: Text(
              t('Falha ao salvar. Tente novamente.', 'Save failed. Try again.'),
            ),
            persist: false,
            showCloseIcon: true,
            action: SnackBarAction(
              label: t('Salvar', 'Save'),
              onPressed: () => save(),
            ),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  String snapshot() => jsonEncode({'shelves': shelves, 'models': models});
  void resetNavigation() {
    shelf = null;
    item = null;
    allItems = false;
    managing = false;
    selecting = false;
    selected.clear();
    trash = false;
    filter = -1;
    year = null;
    query = '';
    grid = false;
  }

  void back() {
    ScaffoldMessenger.of(context).clearSnackBars();
    if (selecting) {
      setState(() {
        selected.clear();
        selecting = false;
      });
      return;
    }
    if (item != null) {
      setState(() => item = null);
      return;
    }
    if (shelf != null || allItems || managing || trash) {
      setState(resetNavigation);
      return;
    }
    Navigator.pop(context);
  }

  List<RecordData> get liveShelves =>
      shelves.where((s) => s['trash'] != true).toList();
  RecordData owner(RecordData e) =>
      shelves.firstWhere((s) => rows(s, 'items').contains(e));
  List<RecordData> get availableEntries => shelf != null
      ? rows(shelf!, 'items')
      : liveShelves.expand((s) => rows(s, 'items')).toList();
  bool get top => shelf == null && !allItems;
  List<RecordData> visible() {
    return (top ? shelves : availableEntries).where((e) {
      if ((e['trash'] == true) != trash) return false;
      if (!top) {
        final s = owner(e);
        if (filter >= 0 && (isRecord(s) || number(e, 'state') != filter))
          return false;
        if (year != null &&
            readDate(isRecord(s) ? e['recordDate'] : firstDate(e))?.year !=
                year)
          return false;
      }
      return (e['title'] as String? ?? '').toLowerCase().contains(query);
    }).toList();
  }

  Future<void> configure({RecordData? original, RecordData? model}) async {
    final initial =
        original ??
        (model == null
            ? newShelf('', 11)
            : {...copyRecord(model), 'items': <RecordData>[]});
    final answer = await Navigator.push<RecordData>(
      context,
      MaterialPageRoute(
        builder: (_) => CollectionEditor(
          initial: initial,
          available: shelves
              .where((s) => s != original && s['trash'] != true)
              .toList(),
          models: models,
          editing: original != null,
        ),
      ),
    );
    if (!mounted || answer == null) return;
    final edited = answer['shelf'] as RecordData;
    if (original != null &&
        (mode(original) != mode(edited) ||
            original['unit'] != edited['unit']) &&
        rows(original, 'items').any((e) => number(e, 'progress') > 0)) {
      final ok = await confirm(
        t('Alterar acompanhamento?', 'Change tracking?'),
        t(
          'O progresso numérico será reiniciado. As imagens, campos e datas serão mantidos.',
          'Numeric progress will reset. Images, fields and dates are kept.',
        ),
      );
      if (!ok || !mounted) return;
    }
    final before = snapshot();
    if (original != null) {
      final existing = rows(original, 'items');
      for (final e in existing) moveItem(e, original, edited);
      edited['items'] = existing;
      original
        ..clear()
        ..addAll(edited);
    } else {
      shelves.add(edited);
    }
    final saved = original ?? edited;
    if (answer['saveModel'] == true) {
      final model = shelfTemplate(copyRecord(saved));
      final i = models.indexWhere(
        (x) =>
            x['title'].toString().toLowerCase() ==
            model['title'].toString().toLowerCase(),
      );
      if (i < 0)
        models.add(model);
      else
        models[i] = model;
    }
    setState(() {
      managing = false;
      shelf = saved;
      item = null;
      allItems = false;
      filter = -1;
      year = null;
      query = '';
      trash = false;
      grid = saved['layout'] == 'grid';
    });
    await save(undo: before, message: t('Coleção salva', 'Collection saved'));
  }

  Future<void> editItem(RecordData s, [RecordData? original]) async {
    final fresh = original == null;
    final data = fresh ? newItem() : original;
    if (fresh && isRecord(s)) data['recordDate'] = dateKey(collectionToday);
    ScaffoldMessenger.of(context).clearSnackBars();
    final updated = await Navigator.push<RecordData>(
      context,
      MaterialPageRoute(
        builder: (_) =>
            CollectionItemEditor(initial: data, shelf: s, isNew: fresh),
      ),
    );
    if (updated == null || !mounted) return;
    if (fresh) {
      rows(s, 'items').add(updated);
      item = updated;
    } else {
      original
        ..clear()
        ..addAll(updated);
      item = original;
    }
    setState(() {
      shelf = s;
      allItems = false;
      filter = -1;
      year = null;
      query = '';
    });
    await save();
  }

  Future<bool> confirm(String title, String body) async =>
      await showDialog<bool>(
        context: context,
        builder: (c) => AlertDialog(
          title: Text(title),
          content: Text(body),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, false),
              child: Text(t('Cancelar', 'Cancel')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c, true),
              child: Text(t('Confirmar', 'Confirm')),
            ),
          ],
        ),
      ) ??
      false;
  Future<void> deleteShelf(RecordData s) async {
    final choices = liveShelves.where((c) => c != s).toList();
    final n = rows(s, 'items').where((e) => e['trash'] != true).length;
    final dest = await showDialog<int>(
      context: context,
      builder: (c) => SimpleDialog(
        title: Text(t('Excluir coleção', 'Delete collection')),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 8),
            child: Text('${s['title']} · $n ' + t('itens', 'items')),
          ),
          SimpleDialogOption(
            onPressed: () => Navigator.pop(c, -1),
            child: Text(
              t(
                'Mover coleção e itens para a lixeira',
                'Move collection and items to trash',
              ),
            ),
          ),
          if (n > 0)
            for (int i = 0; i < choices.length; i++)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(c, i),
                child: Text(
                  t('Mover itens para ', 'Move items to ') +
                      choices[i]['title'],
                ),
              ),
        ],
      ),
    );
    if (dest == null || !mounted) return;
    final before = snapshot();
    if (dest >= 0) {
      final to = choices[dest];
      final moved = rows(s, 'items').where((e) => e['trash'] != true).toList();
      for (final e in moved) {
        moveItem(e, s, to);
        rows(to, 'items').add(e);
        rows(s, 'items').remove(e);
      }
    }
    s['trash'] = true;
    setState(resetNavigation);
    await save(
      undo: before,
      message: t('Coleção excluída', 'Collection deleted'),
    );
  }

  Future<void> deleteModel(RecordData m) async {
    if (!await confirm(
          t('Excluir modelo?', 'Delete template?'),
          t(
            'As coleções criadas com ele permanecerão.',
            'Collections created from it will remain.',
          ),
        ) ||
        !mounted)
      return;
    final before = snapshot();
    models.remove(m);
    await save(undo: before, message: t('Modelo excluído', 'Template deleted'));
  }

  void restoreDefaults() {
    final before = snapshot();
    for (int i = 0; i < templates.length; i++) {
      if (i == 11) continue;
      final name = t(templates[i].$1, templates[i].$2);
      if (!models.any((m) => m['title'] == name))
        models.add(shelfTemplate(newShelf(name, i)));
    }
    save(undo: before, message: t('Modelos restaurados', 'Templates restored'));
  }

  Future<void> bulk(int action) async {
    final targets = selected.toList();
    if (targets.isEmpty) return;
    final before = snapshot();
    if (action == 0) {
      if (!await confirm(
            t('Excluir itens?', 'Delete items?'),
            t(
              'Os itens serão enviados para a lixeira.',
              'Items will be sent to trash.',
            ),
          ) ||
          !mounted)
        return;
      for (final e in targets) e['trash'] = true;
    } else if (action == 1) {
      final dest = await showDialog<RecordData>(
        context: context,
        builder: (c) => SimpleDialog(
          title: Text(t('Mover para coleção', 'Move to collection')),
          children: [
            for (final s in liveShelves)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(c, s),
                child: Text(s['title']),
              ),
          ],
        ),
      );
      if (dest == null || !mounted) return;
      for (final e in targets) {
        final from = owner(e);
        if (from != dest) {
          moveItem(e, from, dest);
          rows(from, 'items').remove(e);
          rows(dest, 'items').add(e);
        }
      }
    } else {
      final st = await showDialog<int>(
        context: context,
        builder: (c) => SimpleDialog(
          title: Text(t('Alterar situação', 'Change status')),
          children: [
            for (int i = 0; i < 5; i++)
              SimpleDialogOption(
                onPressed: () => Navigator.pop(c, i),
                child: Text(itemStates(context, newShelf('', 11))[i]),
              ),
          ],
        ),
      );
      if (st == null || !mounted) return;
      for (final e in targets) {
        if (!isRecord(owner(e)) && !hasParts(e)) setItemState(e, st);
      }
    }
    setState(() {
      selecting = false;
      selected.clear();
    });
    await save(undo: before, message: t('Itens atualizados', 'Items updated'));
  }

  Future<void> progress(RecordData e, int n) async {
    if (busy || hasParts(e)) return;
    try {
      setProgress(e, n);
    } catch (_) {
      return;
    }
    await save();
  }

  Future<void> changeState(RecordData e, int st) async {
    if (busy || hasParts(e)) return;
    try {
      setItemState(e, st);
    } catch (_) {
      return;
    }
    await save();
  }

  Future<void> repeat(RecordData e) async {
    if (busy || hasParts(e)) return;
    if (number(e, 'state') != 3 && number(e, 'progress') > 0) {
      if (!await confirm(
            t('Reiniciar progresso?', 'Reset progress?'),
            t(
              'O progresso atual voltará a zero e a primeira conclusão será mantida.',
              'Current progress returns to zero and first completion is kept.',
            ),
          ) ||
          !mounted)
        return;
    }
    if (startRepeat(e)) await save();
  }

  Future<void> directProgress(RecordData e) async {
    int? n = number(e, 'progress');
    final total = number(e, 'total');
    final value = await showDialog<int>(
      context: context,
      builder: (c) => StatefulBuilder(
        builder: (c, update) => AlertDialog(
          title: Text(t('Atualizar progresso', 'Update progress')),
          content: TextFormField(
            initialValue: '$n',
            autofocus: true,
            keyboardType: TextInputType.number,
            onChanged: (v) => update(() => n = int.tryParse(v)),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c),
              child: Text(t('Cancelar', 'Cancel')),
            ),
            FilledButton(
              onPressed: n != null && n! >= 0 && (total == 0 || n! <= total)
                  ? () => Navigator.pop(c, n)
                  : null,
              child: Text(t('Salvar', 'Save')),
            ),
          ],
        ),
      ),
    );
    if (value != null && mounted) await progress(e, value);
  }

  Widget controls(RecordData s, RecordData e, {bool compact = false}) {
    final n = number(e, 'progress'),
        total = number(e, 'total'),
        st = number(e, 'state');
    if (isRecord(s)) return const SizedBox.shrink();
    if (hasParts(e))
      return Text(
        '${itemParts(e).where((p) => number(p, 'state') == 3).length} / ${itemParts(e).length} ' +
            t('partes concluídas', 'parts completed'),
        style: Theme.of(context).textTheme.bodySmall,
      );
    if (!isCount(s)) {
      if (st == 3 && !repeatable(s)) return const SizedBox.shrink();
      return FilledButton.tonal(
        onPressed: busy
            ? null
            : st == 3
            ? () => repeat(e)
            : () => changeState(e, st == 1 ? 3 : 1),
        child: Text(
          st == 3
              ? t('Começar novamente', 'Start again')
              : st == 1
              ? (number(s, 'type') == 0
                    ? t('Zerar', 'Finish')
                    : t('Concluir', 'Complete'))
              : st == 2
              ? t('Retomar', 'Resume')
              : t('Começar', 'Start'),
        ),
      );
    }
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          tooltip: t('Diminuir', 'Decrease'),
          onPressed: busy || n <= 0 ? null : () => progress(e, n - 1),
          icon: const Icon(Icons.remove),
        ),
        TextButton(
          onPressed: busy ? null : () => directProgress(e),
          child: Text(
            '$n / ${total == 0 ? '∞' : total}',
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        IconButton.filledTonal(
          tooltip: t('Aumentar', 'Increase'),
          onPressed: busy || st == 3 || total > 0 && n >= total
              ? null
              : () => progress(e, n + 1),
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }

  Widget meter(RecordData s, RecordData e) =>
      isCount(s) && number(e, 'total') > 0
      ? Padding(
          padding: const EdgeInsets.only(top: 8),
          child: LinearProgressIndicator(
            borderRadius: BorderRadius.circular(8),
            value: (number(e, 'progress') / number(e, 'total'))
                .clamp(0.0, 1.0)
                .toDouble(),
            color: shelfColor(context, s),
          ),
        )
      : const SizedBox.shrink();
  String displayDate(Object? raw) {
    final d = readDate(raw);
    return d == null
        ? '—'
        : MaterialLocalizations.of(context).formatMediumDate(d);
  }

  Future<void> editPart(RecordData s, RecordData e, [int? index]) async {
    ScaffoldMessenger.of(context).clearSnackBars();
    final original = index == null
        ? (newPart(s)..['unit'] = unitLabel(context, s))
        : itemParts(e)[index];
    final updated = await Navigator.push<RecordData>(
      context,
      MaterialPageRoute(
        builder: (_) => CollectionItemEditor(
          initial: original,
          shelf: s,
          isPart: true,
          isNew: index == null,
        ),
      ),
    );
    if (updated == null || !mounted) return;
    if (index == null) {
      addPart(
        s,
        e,
        updated,
        originalTitle: t('Parte original', 'Original part'),
      );
    } else {
      itemParts(e)[index] = updated;
      refreshParts(s, e);
    }
    await save();
  }

  Future<void> partProgress(
    RecordData s,
    RecordData e,
    RecordData p,
    int n,
  ) async {
    if (busy) return;
    try {
      setProgress(p, n);
      refreshParts(s, e);
    } catch (_) {
      return;
    }
    await save();
  }

  Future<void> quickStatus(RecordData s, RecordData e) async {
    if (busy || hasParts(e)) return;
    final value = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    t('Situação', 'Status'),
                    style: Theme.of(c).textTheme.titleLarge,
                  ),
                ),
              ),
              for (int i = 0; i < 5; i++)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 24),
                  leading: Icon(
                    [
                      Icons.bookmark_border,
                      Icons.play_circle_outline,
                      Icons.pause_circle_outline,
                      Icons.check_circle_outline,
                      Icons.cancel_outlined,
                    ][i],
                  ),
                  title: Text(itemStates(c, s)[i]),
                  selected: number(e, 'state') == i,
                  trailing: number(e, 'state') == i
                      ? const Icon(Icons.check)
                      : null,
                  onTap: () => Navigator.pop(c, i),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      ),
    );
    if (value != null && mounted) await changeState(e, value);
  }

  void viewImage(RecordData s, RecordData e, String key) {
    if (e[key] == null) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => Scaffold(
          appBar: AppBar(title: Text(e['title'])),
          body: Center(
            child: InteractiveViewer(
              child: LibraryCover(
                data: {'cover': e[key]},
                shelf: s,
                width: double.infinity,
                height: double.infinity,
                contain: true,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget partRow(RecordData s, RecordData e, RecordData p, int i) {
    final ps = partShelf(s, p),
        n = number(p, 'progress'),
        total = number(p, 'total');
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                if (p['cover'] != null) ...[
                  LibraryCover(data: p, shelf: ps, width: 45, height: 60),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: InkWell(
                    onTap: () => editPart(s, e, i),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          p['title'],
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          [
                            if ((p['kind'] ?? '').toString().isNotEmpty)
                              p['kind'],
                            stateLabel(context, ps, p),
                          ].join(' · '),
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        if (isCount(ps))
                          Text(
                            '$n / ${total == 0 ? '∞' : total} ' +
                                unitLabel(context, ps),
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                      ],
                    ),
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (v) async {
                    if (v == 'edit') {
                      await editPart(s, e, i);
                    }
                    if (v == 'up' || v == 'down') {
                      final list = itemParts(e),
                          target = i + (v == 'up' ? -1 : 1);
                      if (target >= 0 && target < list.length) {
                        final previous = list[target];
                        list[target] = list[i];
                        list[i] = previous;
                        await save();
                      }
                    }
                    if (v == 'delete' &&
                        await confirm(
                          t('Excluir parte?', 'Delete part?'),
                          t(
                            'O restante do item será mantido.',
                            'The rest of the item will be kept.',
                          ),
                        ) &&
                        mounted) {
                      final before = snapshot();
                      removePart(s, e, i);
                      await save(
                        undo: before,
                        message: t('Parte excluída', 'Part deleted'),
                      );
                    }
                  },
                  itemBuilder: (_) => [
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(t('Editar', 'Edit')),
                    ),
                    if (i > 0)
                      PopupMenuItem(
                        value: 'up',
                        child: Text(t('Mover para cima', 'Move up')),
                      ),
                    if (i < itemParts(e).length - 1)
                      PopupMenuItem(
                        value: 'down',
                        child: Text(t('Mover para baixo', 'Move down')),
                      ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(t('Excluir', 'Delete')),
                    ),
                  ],
                ),
              ],
            ),
            if (isCount(ps)) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  Expanded(child: meter(ps, p)),
                  IconButton.filledTonal(
                    tooltip: t('Diminuir', 'Decrease'),
                    onPressed: busy || n == 0
                        ? null
                        : () => partProgress(s, e, p, n - 1),
                    icon: const Icon(Icons.remove),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filledTonal(
                    tooltip: t('Aumentar', 'Increase'),
                    onPressed:
                        busy ||
                            number(p, 'state') == 3 ||
                            total > 0 && n >= total
                        ? null
                        : () => partProgress(s, e, p, n + 1),
                    icon: const Icon(Icons.add),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget detail(RecordData s, RecordData e) {
    final theme = Theme.of(context),
        list = itemParts(e),
        derived = list.isNotEmpty;
    final description = (e['description'] ?? '').toString().trim();
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
      children: [
        if (e['banner'] != null) ...[
          InkWell(
            onTap: () => viewImage(s, e, 'banner'),
            child: LibraryCover(
              data: {'cover': e['banner']},
              shelf: s,
              width: double.infinity,
              height: 150,
              contain: true,
            ),
          ),
          const SizedBox(height: 16),
        ],
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 2,
              child: LayoutBuilder(
                builder: (_, b) => InkWell(
                  onTap: e['cover'] == null
                      ? null
                      : () => viewImage(s, e, 'cover'),
                  child: LibraryCover(
                    data: e,
                    shelf: s,
                    width: b.maxWidth,
                    height: (b.maxWidth * 1.45).clamp(108.0, 220.0).toDouble(),
                    contain: true,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              flex: 3,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(s['title'], style: theme.textTheme.bodySmall),
                  const SizedBox(height: 6),
                  Text(e['title'], style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  if (derived)
                    Text(
                      '${list.where((p) => number(p, 'state') == 3).length} / ${list.length} ' +
                          t('partes concluídas', 'parts completed'),
                      style: theme.textTheme.bodyMedium,
                    )
                  else if (isCount(s)) ...[
                    Text(
                      '${number(e, 'progress')} / ${number(e, 'total') == 0 ? '∞' : number(e, 'total')} ' +
                          unitLabel(context, s),
                      style: theme.textTheme.bodyMedium,
                    ),
                    meter(s, e),
                  ],
                  if (!isRecord(s)) ...[
                    const SizedBox(height: 12),
                    FilledButton(
                      onPressed: busy || derived
                          ? null
                          : () => quickStatus(s, e),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Flexible(
                            child: Text(
                              stateLabel(context, s, e),
                              textAlign: TextAlign.center,
                            ),
                          ),
                          if (!derived) const Icon(Icons.arrow_drop_down),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 8),
                  OutlinedButton.icon(
                    onPressed: busy ? null : () => editItem(s, e),
                    icon: const Icon(Icons.edit_outlined),
                    label: Text(t('Editar item', 'Edit item')),
                  ),
                ],
              ),
            ),
          ],
        ),
        if (description.isNotEmpty) ...[
          const Divider(height: 36),
          Text(
            t('Descrição', 'Description'),
            style: theme.textTheme.titleLarge,
          ),
          const SizedBox(height: 12),
          _ExpandableDescription(description: description),
        ],
        const Divider(height: 36),
        if (isRecord(s))
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t('Data', 'Date')),
            trailing: Text(displayDate(e['recordDate'])),
          )
        else ...[
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t('Começou', 'Started')),
            trailing: Text(displayDate(startDate(e))),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t('Primeira conclusão', 'First completion')),
            trailing: Text(displayDate(firstDate(e))),
          ),
          if (repeatable(s))
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(repetitionLabel(context, s)),
              trailing: Text('${repeatDates(e).length}'),
            ),
        ],
        for (final f in fields(s))
          if ((e['extra:${f['name']}'] ?? '').toString().isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(f['name']),
              subtitle: Text(
                f['type'] == 'date'
                    ? displayDate(e['extra:${f['name']}'])
                    : e['extra:${f['name']}'].toString(),
              ),
            ),
        if (e['platform'] != null && e['platform'] != '')
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(t('Plataforma', 'Platform')),
            subtitle: Text(e['platform']),
          ),
        for (final k in e.keys.where(
          (k) =>
              k.startsWith('extra:') &&
              !fields(s).any((f) => f['name'] == k.substring(6)),
        ))
          if ((e[k] ?? '').toString().isNotEmpty)
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: Text(k.substring(6)),
              subtitle: Text(e[k].toString()),
            ),
        const Divider(height: 36),
        Row(
          children: [
            Expanded(
              child: Text(
                list.isEmpty
                    ? t('Partes', 'Parts')
                    : t('Partes', 'Parts') + ' · ${list.length}',
                style: theme.textTheme.titleLarge,
              ),
            ),
            IconButton(
              tooltip: t('Adicionar parte', 'Add part'),
              onPressed: busy ? null : () => editPart(s, e),
              icon: const Icon(Icons.add),
            ),
          ],
        ),
        const SizedBox(height: 8),
        for (int i = 0; i < list.length; i++) partRow(s, e, list[i], i),
        const SizedBox(height: 8),
        OutlinedButton.icon(
          onPressed: busy ? null : () => editPart(s, e),
          icon: const Icon(Icons.add),
          label: Text(t('Adicionar parte', 'Add part')),
        ),
      ],
    );
  }

  void openShelf(RecordData s) {
    setState(() {
      shelf = s;
      allItems = false;
      grid = s['layout'] == 'grid';
      query = '';
      filter = -1;
      year = null;
      trash = false;
    });
  }

  Widget entryCard(RecordData e, {bool tileGrid = false}) {
    final s = owner(e), chosen = selected.contains(e);
    void open() {
      if (selecting) {
        setState(() => chosen ? selected.remove(e) : selected.add(e));
      } else if (!trash) {
        setState(() => item = e);
      }
    }

    final info = isRecord(s)
        ? displayDate(e['recordDate'])
        : stateLabel(context, s, e) +
              (repeatDates(e).isNotEmpty && repeatable(s)
                  ? ' · ${repeatDates(e).length} ' +
                        repetitionLabel(context, s).toLowerCase()
                  : '');
    final body = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          e['title'],
          style: Theme.of(context).textTheme.titleMedium,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
        ),
        if (allItems || top)
          Text(s['title'], style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 4),
        Text(info, style: Theme.of(context).textTheme.bodySmall),
        meter(s, e),
      ],
    );
    if (tileGrid)
      return Card(
        clipBehavior: Clip.antiAlias,
        color: chosen ? Theme.of(context).colorScheme.secondaryContainer : null,
        child: InkWell(
          onTap: open,
          onLongPress: trash || top
              ? null
              : () => setState(() {
                  selecting = true;
                  selected.add(e);
                }),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    LibraryCover(
                      data: e,
                      shelf: s,
                      width: double.infinity,
                      height: double.infinity,
                    ),
                    if (selecting)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Checkbox(
                          value: chosen,
                          onChanged: (_) => open(),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(padding: const EdgeInsets.all(10), child: body),
              if (!selecting && !trash && !isRecord(s))
                Padding(
                  padding: const EdgeInsets.fromLTRB(6, 0, 6, 6),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: controls(s, e),
                  ),
                ),
            ],
          ),
        ),
      );
    return Card(
      color: chosen ? Theme.of(context).colorScheme.secondaryContainer : null,
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: open,
        onLongPress: trash || top
            ? null
            : () => setState(() {
                selecting = true;
                selected.add(e);
              }),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              if (selecting) Checkbox(value: chosen, onChanged: (_) => open()),
              LibraryCover(data: e, shelf: s),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    body,
                    if (!selecting && !trash && !isRecord(s))
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: controls(s, e),
                        ),
                      ),
                  ],
                ),
              ),
              if (trash)
                IconButton(
                  tooltip: t('Restaurar', 'Restore'),
                  icon: const Icon(Icons.restore),
                  onPressed: () {
                    e.remove('trash');
                    save();
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget shelfCard(RecordData s) => Card(
    child: ListTile(
      leading: LibraryCover(data: s, shelf: s, width: 44, height: 48),
      title: Text(s['title']),
      subtitle: Text(
        '${rows(s, 'items').where((e) => e['trash'] != true).length} ' +
            t('itens', 'items'),
      ),
      trailing: trash
          ? IconButton(
              tooltip: t('Restaurar', 'Restore'),
              icon: const Icon(Icons.restore),
              onPressed: () {
                s.remove('trash');
                save();
              },
            )
          : const Icon(Icons.chevron_right),
      onTap: trash ? null : () => openShelf(s),
    ),
  );
  Widget heading(String title, {Widget? action}) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
    child: Row(
      children: [
        Expanded(
          child: Text(title, style: Theme.of(context).textTheme.titleLarge),
        ),
        ?action,
      ],
    ),
  );
  Widget yearBar() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        IconButton(
          tooltip: t('Ano anterior', 'Previous year'),
          onPressed: () =>
              setState(() => year = (year ?? collectionToday.year) - 1),
          icon: const Icon(Icons.chevron_left),
        ),
        TextButton(
          onPressed: () => setState(() => year = collectionToday.year),
          child: Text(year == null ? t('Todos os anos', 'All years') : '$year'),
        ),
        IconButton(
          tooltip: t('Próximo ano', 'Next year'),
          onPressed: year != null && year! < collectionToday.year
              ? () => setState(() => year = year! + 1)
              : null,
          icon: const Icon(Icons.chevron_right),
        ),
        if (year != null)
          IconButton(
            tooltip: t('Todos os anos', 'All years'),
            onPressed: () => setState(() => year = null),
            icon: const Icon(Icons.close),
          ),
      ],
    );
  }

  List<Widget> groupWidgets(List<RecordData> data) {
    List<Widget> group(List<RecordData> a, String? label) {
      if (a.isEmpty) return [];
      return [
        if (label != null) heading('$label · ${a.length}'),
        if (grid && !trash)
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 210,
              mainAxisExtent: 250,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
            ),
            itemCount: a.length,
            itemBuilder: (_, i) => entryCard(a[i], tileGrid: true),
          )
        else
          for (final e in a)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: entryCard(e),
            ),
      ];
    }

    if (trash || filter >= 0) return group(data, null);
    final stateNames = shelf == null
        ? [
            t('Quero começar', 'Wishlist'),
            t('Em andamento', 'In progress'),
            t('Pausados', 'Paused'),
            t('Concluídos', 'Completed'),
            t('Abandonados', 'Dropped'),
          ]
        : itemStates(context, shelf!);
    return [
      for (final st in [1, 0, 2, 3, 4])
        ...group(
          data
              .where((e) => !isRecord(owner(e)) && number(e, 'state') == st)
              .toList(),
          stateNames[st],
        ),
      ...group(
        data.where((e) => isRecord(owner(e))).toList(),
        shelf == null ? t('Registros', 'Records') : null,
      ),
    ];
  }

  Widget browse() {
    final data = visible();
    final continuing = top && !trash && query.isEmpty
        ? liveShelves
              .where((s) => !isRecord(s))
              .expand((s) => rows(s, 'items'))
              .where((e) => e['trash'] != true && number(e, 'state') == 1)
              .take(3)
              .toList()
        : <RecordData>[];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        TextField(
          key: ValueKey('${shelf?.hashCode}/$allItems/$trash'),
          onChanged: (v) => setState(() => query = v.trim().toLowerCase()),
          decoration: InputDecoration(
            prefixIcon: const Icon(Icons.search),
            hintText: t('Pesquisar', 'Search'),
          ),
        ),
        if (top && !trash) ...[
          if (continuing.isNotEmpty) ...[
            heading(t('Continuar', 'Continue')),
            entryCard(continuing.first),
          ],
          heading(
            t('Minhas coleções', 'My collections'),
            action: TextButton(
              onPressed: () => setState(() => managing = true),
              child: Text(t('Gerenciar', 'Manage')),
            ),
          ),
          if (liveShelves.isNotEmpty)
            OutlinedButton.icon(
              onPressed: () => setState(() {
                allItems = true;
                grid = false;
                query = '';
              }),
              icon: const Icon(Icons.view_list_outlined),
              label: Text(t('Todos os itens', 'All items')),
            ),
        ],
        if (!top && !trash) ...[
          const SizedBox(height: 12),
          if (shelf == null || !isRecord(shelf!))
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  for (int i = -1; i < 5; i++)
                    Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: StreakFilter(
                        label: Text(
                          i < 0
                              ? t('Todos', 'All')
                              : itemStates(
                                  context,
                                  shelf ?? newShelf('', 11),
                                )[i],
                        ),
                        selected: filter == i,
                        onSelected: (_) => setState(() => filter = i),
                      ),
                    ),
                ],
              ),
            ),
          yearBar(),
        ],
        if (trash) heading(t('Lixeira', 'Trash')),
        if (selecting)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  Text('${selected.length} ' + t('selecionados', 'selected')),
                  TextButton(
                    onPressed: () => setState(() {
                      if (selected.containsAll(data))
                        selected.clear();
                      else
                        selected.addAll(data);
                    }),
                    child: Text(t('Selecionar todos', 'Select all')),
                  ),
                  if (selected.isNotEmpty) ...[
                    TextButton(
                      onPressed: () => bulk(1),
                      child: Text(t('Mover', 'Move')),
                    ),
                    if (selected.any((e) => !isRecord(owner(e))))
                      TextButton(
                        onPressed: () => bulk(2),
                        child: Text(t('Situação', 'Status')),
                      ),
                    TextButton(
                      onPressed: () => bulk(0),
                      child: Text(t('Excluir', 'Delete')),
                    ),
                  ],
                  TextButton(
                    onPressed: back,
                    child: Text(t('Cancelar', 'Cancel')),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        if (data.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              top && !trash
                  ? t(
                      'Toque em + para criar uma coleção do zero ou usar um modelo.',
                      'Tap + to create from scratch or use a template.',
                    )
                  : t('Nenhum item neste filtro.', 'No items in this filter.'),
              textAlign: TextAlign.center,
            ),
          ),
        if (top)
          LayoutBuilder(
            builder: (c, box) {
              if (trash ||
                  box.maxWidth < 540 ||
                  MediaQuery.textScalerOf(c).scale(16) > 21)
                return Column(
                  children: [
                    for (final s in data)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: shelfCard(s),
                      ),
                  ],
                );
              final columns = (box.maxWidth / 220).floor().clamp(2, 4).toInt();
              return Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final s in data)
                    SizedBox(
                      width: (box.maxWidth - (columns - 1) * 10) / columns,
                      child: shelfCard(s),
                    ),
                ],
              );
            },
          )
        else
          ...groupWidgets(data),
        if (top && !trash && continuing.length > 1) ...[
          heading(t('Em andamento', 'In progress')),
          for (final e in continuing.skip(1))
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: entryCard(e),
            ),
        ],
      ],
    );
  }

  Widget management() => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      heading(
        t('Minhas coleções', 'My collections'),
        action: TextButton(
          onPressed: () => configure(),
          child: Text(t('Criar', 'Create')),
        ),
      ),
      if (liveShelves.isEmpty)
        Text(t('Nenhuma coleção criada.', 'No collections created.')),
      for (final s in liveShelves)
        Card(
          child: ListTile(
            leading: Icon(shelfIcon(s), color: shelfColor(context, s)),
            title: Text(s['title']),
            subtitle: Text(modeLabel(context, mode(s))),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  tooltip: t('Editar', 'Edit'),
                  onPressed: () => configure(original: s),
                  icon: const Icon(Icons.edit_outlined),
                ),
                IconButton(
                  tooltip: t('Excluir', 'Delete'),
                  onPressed: () => deleteShelf(s),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        ),
      heading(t('Meus modelos', 'My templates')),
      for (final m in models)
        Card(
          child: ListTile(
            leading: Icon(shelfIcon(m)),
            title: Text(m['title']),
            subtitle: Text(modeLabel(context, mode(m))),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextButton(
                  onPressed: () => configure(model: m),
                  child: Text(t('Usar', 'Use')),
                ),
                IconButton(
                  tooltip: t('Excluir modelo', 'Delete template'),
                  onPressed: () => deleteModel(m),
                  icon: const Icon(Icons.delete_outline),
                ),
              ],
            ),
          ),
        ),
      const SizedBox(height: 12),
      OutlinedButton(
        onPressed: restoreDefaults,
        child: Text(t('Restaurar modelos padrão', 'Restore default templates')),
      ),
    ],
  );
  void stats() {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => CollectionStatisticsPage(
          shelves: liveShelves,
          initial: item != null ? owner(item!) : shelf,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final active = item ?? shelf;
    final atRoot =
        active == null && !allItems && !managing && !trash && !selecting;
    return PopScope(
      canPop: atRoot && !busy,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && !busy) back();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: BackButton(onPressed: busy ? null : back),
          title: Text(
            managing
                ? t('Gerenciar coleções', 'Manage collections')
                : allItems && item == null
                ? t('Todos os itens', 'All items')
                : item != null
                ? owner(item!)['title']
                : active?['title'] ?? t('Coleções', 'Collections'),
          ),
          actions: [
            if (!managing && !trash && !selecting)
              IconButton(
                tooltip: t('Estatísticas', 'Statistics'),
                onPressed: stats,
                icon: const Icon(Icons.bar_chart),
              ),
            if (!managing && item == null && !top && !trash && !selecting)
              IconButton(
                tooltip: t('Selecionar', 'Select'),
                onPressed: () => setState(() => selecting = true),
                icon: const Icon(Icons.checklist),
              ),
            if (!selecting && !managing)
              PopupMenuButton<String>(
                enabled: !busy,
                onSelected: (v) async {
                  switch (v) {
                    case 'layout':
                      setState(() => grid = !grid);
                      if (shelf != null) {
                        shelf!['layout'] = grid ? 'grid' : 'list';
                        await save();
                      }
                      break;
                    case 'trash':
                      setState(() {
                        trash = !trash;
                        query = '';
                        filter = -1;
                        year = null;
                      });
                      break;
                    case 'manage':
                      setState(() => managing = true);
                      break;
                    case 'edit':
                      if (item == null)
                        await configure(original: shelf);
                      else
                        await editItem(owner(item!), item);
                      break;
                    case 'delete':
                      if (item == null && shelf != null)
                        await deleteShelf(shelf!);
                      else if (item != null) {
                        if (await confirm(
                              t('Excluir item?', 'Delete item?'),
                              t(
                                'O item será enviado para a lixeira.',
                                'The item will be sent to trash.',
                              ),
                            ) &&
                            mounted) {
                          final before = snapshot();
                          item!['trash'] = true;
                          setState(() => item = null);
                          await save(
                            undo: before,
                            message: t('Item excluído', 'Item deleted'),
                          );
                        }
                      }
                      break;
                  }
                },
                itemBuilder: (_) => [
                  if (item == null && !top && !trash)
                    PopupMenuItem(
                      value: 'layout',
                      child: Text(
                        grid ? t('Lista', 'List') : t('Grade', 'Grid'),
                      ),
                    ),
                  if (item == null)
                    PopupMenuItem(
                      value: 'trash',
                      child: Text(
                        trash
                            ? t('Voltar à lista', 'Back to list')
                            : t('Lixeira', 'Trash'),
                      ),
                    ),
                  if (top && !trash)
                    PopupMenuItem(
                      value: 'manage',
                      child: Text(t('Gerenciar', 'Manage')),
                    ),
                  if (active != null && !trash) ...[
                    PopupMenuItem(
                      value: 'edit',
                      child: Text(t('Editar', 'Edit')),
                    ),
                    PopupMenuItem(
                      value: 'delete',
                      child: Text(t('Excluir', 'Delete')),
                    ),
                  ],
                ],
              ),
          ],
        ),
        body: SafeArea(
          child: AbsorbPointer(
            absorbing: busy,
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 1120),
                child: managing
                    ? management()
                    : item != null
                    ? LayoutBuilder(
                        builder: (c, b) => b.maxWidth >= 950
                            ? Row(
                                children: [
                                  SizedBox(
                                    width: 340,
                                    child: ListView(
                                      padding: const EdgeInsets.all(12),
                                      children: [
                                        for (final e in rows(
                                          owner(item!),
                                          'items',
                                        ).where((e) => e['trash'] != true))
                                          entryCard(e),
                                      ],
                                    ),
                                  ),
                                  const VerticalDivider(width: 1),
                                  Expanded(child: detail(owner(item!), item!)),
                                ],
                              )
                            : detail(owner(item!), item!),
                      )
                    : browse(),
              ),
            ),
          ),
        ),
        floatingActionButton:
            managing || item != null || trash || selecting || allItems
            ? null
            : FloatingActionButton(
                tooltip: t('Adicionar', 'Add'),
                onPressed: busy
                    ? null
                    : () => shelf == null ? configure() : editItem(shelf!),
                child: const Icon(Icons.add),
              ),
      ),
    );
  }
}

class CollectionStatisticsPage extends StatefulWidget {
  const CollectionStatisticsPage({
    super.key,
    required this.shelves,
    this.initial,
  });
  final List<RecordData> shelves;
  final RecordData? initial;
  @override
  State<CollectionStatisticsPage> createState() =>
      _CollectionStatisticsPageState();
}

class _CollectionStatisticsPageState extends State<CollectionStatisticsPage> {
  late RecordData? chosen = widget.initial;
  int year = collectionToday.year;
  String t(String pt, String en) => tr(context, pt, en);
  Widget metric(String label, int value, IconData icon, Color color) => Card(
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: color),
          const SizedBox(height: 12),
          Text('$value', style: statNumber(context, 26)),
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    ),
  );
  @override
  Widget build(BuildContext context) {
    final data = chosen == null
        ? widget.shelves.where((s) => !isRecord(s)).toList()
        : [chosen!];
    final st = CollectionStats(data, year: year), total = CollectionStats(data);
    final recordOnly = chosen != null && isRecord(chosen!);
    final color = chosen == null
        ? Theme.of(context).colorScheme.primary
        : shelfColor(context, chosen!);
    final entries = data
        .expand((s) => rows(s, 'items'))
        .where((e) => e['trash'] != true)
        .length;
    return Scaffold(
      appBar: AppBar(
        title: Text(t('Estatísticas das coleções', 'Collection statistics')),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1050),
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: StreakFilter(
                          label: Text(t('Todas', 'All')),
                          selected: chosen == null,
                          onSelected: (_) => setState(() => chosen = null),
                        ),
                      ),
                      for (final s in widget.shelves)
                        Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: StreakFilter(
                            label: Text(s['title']),
                            selected: chosen == s,
                            onSelected: (_) => setState(() => chosen = s),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    IconButton.filledTonal(
                      tooltip: t('Ano anterior', 'Previous year'),
                      onPressed: () => setState(() => year--),
                      icon: const Icon(Icons.chevron_left),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      child: Text(
                        '$year',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ),
                    IconButton.filledTonal(
                      tooltip: t('Próximo ano', 'Next year'),
                      onPressed: year < collectionToday.year
                          ? () => setState(() => year++)
                          : null,
                      icon: const Icon(Icons.chevron_right),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                if (!recordOnly)
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('Conclusões por dia', 'Completions by day'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          YearHeatmap(
                            year: year,
                            color: color,
                            dailyCounts: st.daily,
                            maxCount: st.daily.values.fold(
                              1,
                              (a, b) => a > b ? a : b,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                if (recordOnly) ...[
                  Row(
                    children: [
                      Expanded(
                        child: metric(
                          t('Registros no total', 'Total records'),
                          entries,
                          Icons.collections_bookmark_outlined,
                          color,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: metric(
                          t('Registros no ano', 'Records this year'),
                          st.records,
                          Icons.calendar_today,
                          color,
                        ),
                      ),
                    ],
                  ),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('Registros por mês', 'Records by month'),
                            style: Theme.of(context).textTheme.titleMedium,
                          ),
                          const SizedBox(height: 12),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              for (int i = 0; i < 12; i++)
                                Expanded(
                                  child: Column(
                                    children: [
                                      Text(
                                        '${st.months[i]}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.labelSmall,
                                      ),
                                      const SizedBox(height: 6),
                                      Container(
                                        height: 90,
                                        alignment: Alignment.bottomCenter,
                                        margin: const EdgeInsets.symmetric(
                                          horizontal: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Theme.of(
                                            context,
                                          ).colorScheme.surfaceContainerHighest,
                                          borderRadius: BorderRadius.circular(
                                            6,
                                          ),
                                        ),
                                        child: FractionallySizedBox(
                                          heightFactor:
                                              st.months[i] /
                                              st.months.fold(
                                                1,
                                                (a, b) => a > b ? a : b,
                                              ),
                                          widthFactor: 1,
                                          child: DecoratedBox(
                                            decoration: BoxDecoration(
                                              color: color,
                                              borderRadius:
                                                  BorderRadius.circular(6),
                                            ),
                                          ),
                                        ),
                                      ),
                                      Text(
                                        '${i + 1}',
                                        style: Theme.of(
                                          context,
                                        ).textTheme.labelSmall,
                                      ),
                                    ],
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ] else ...[
                  Row(
                    children: [
                      Expanded(
                        child: metric(
                          t('Conclusões', 'Completions'),
                          st.finishes,
                          Icons.check_circle_outline,
                          color,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: metric(
                          t('Em andamento agora', 'Active now'),
                          st.active,
                          Icons.layers_outlined,
                          Colors.teal,
                        ),
                      ),
                    ],
                  ),
                  Row(
                    children: [
                      Expanded(
                        child: metric(
                          t('Repetições registradas', 'Repeats recorded'),
                          st.replays,
                          Icons.replay,
                          Colors.amber,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: metric(
                          t('Dias com conclusões', 'Days completed'),
                          st.daily.length,
                          Icons.calendar_month,
                          Colors.blue,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Card(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t('Conclusões', 'Completions'),
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          if (chosen == null)
                            for (final s in data)
                              ListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(s['title']),
                                trailing: Text(
                                  '${CollectionStats([s], year: year).finishes}',
                                ),
                              ),
                          const Divider(),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(t('Total no ano', 'Total this year')),
                            trailing: Text('${st.finishes}'),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(t('Todo o período', 'All time')),
                            trailing: Text('${total.finishes}'),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpandableDescription extends StatefulWidget {
  const _ExpandableDescription({required this.description});
  final String description;
  @override
  State<_ExpandableDescription> createState() => _ExpandableDescriptionState();
}

class _ExpandableDescriptionState extends State<_ExpandableDescription> {
  bool expanded = false;
  @override
  void didUpdateWidget(covariant _ExpandableDescription oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.description != widget.description) expanded = false;
  }

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        widget.description,
        maxLines: expanded ? null : 4,
        overflow: expanded ? null : TextOverflow.ellipsis,
      ),
      if (widget.description.length > 140 || widget.description.contains('\n'))
        Align(
          alignment: Alignment.centerRight,
          child: TextButton(
            onPressed: () => setState(() => expanded = !expanded),
            child: Text(
              expanded
                  ? tr(context, 'Ler menos', 'Read less')
                  : tr(context, 'Ler mais', 'Read more'),
            ),
          ),
        ),
    ],
  );
}
