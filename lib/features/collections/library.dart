import 'dart:convert';
import 'package:streak/core/extensions/date_extensions.dart';

typedef RecordData = Map<String, dynamic>;
const libraryKey = 'plusCollectionsV1';
const templatesKey = 'plusCollectionTemplatesV1';
const templates = [
  ('Jogos', 'Games', ''),
  ('Filmes', 'Movies', ''),
  ('Séries', 'Shows', 'ep'),
  ('Livros', 'Books', 'p'),
  ('Mangás', 'Manga', 'ch'),
  ('Animes', 'Anime', 'ep'),
  ('Cursos', 'Courses', 'lesson'),
  ('Certificados', 'Certificates', ''),
  ('Memórias', 'Memories', ''),
  ('Audiolivros', 'Audiobooks', 'ch'),
  ('Podcasts', 'Podcasts', 'ep'),
  ('Personalizada', 'Custom', ''),
  ('Desenhos', 'Drawings', ''),
];
RecordData copyRecord(RecordData row) =>
    jsonDecode(jsonEncode(row)) as RecordData;
List<RecordData> rows(RecordData data, String key) =>
    ((data[key] as List?) ?? const []).cast<RecordData>();
int number(RecordData row, String key) => (row[key] as num?)?.toInt() ?? 0;
String mode(RecordData shelf) =>
    shelf['mode'] as String? ??
    ((shelf['unit'] as String? ?? '').isNotEmpty
        ? 'count'
        : number(shelf, 'type') == 8 || number(shelf, 'type') == 12
        ? 'record'
        : 'status');
bool isRecord(RecordData shelf) => mode(shelf) == 'record';
bool isCount(RecordData shelf) => mode(shelf) == 'count';
bool repeatable(RecordData shelf) =>
    !isRecord(shelf) &&
    (shelf['repeat'] as bool? ??
        [0, 1, 2, 3, 4, 5, 9, 10].contains(number(shelf, 'type')));
List<RecordData> fields(RecordData shelf) =>
    ((shelf['fields'] as List?) ?? const [])
        .map<RecordData>(
          (f) => f is String
              ? {'name': f, 'type': 'text'}
              : Map<String, dynamic>.from(f as Map),
        )
        .toList();
RecordData newShelf(String title, int type) => {
  'title': title,
  'type': type,
  'unit': templates[type].$3,
  'mode': templates[type].$3.isNotEmpty
      ? 'count'
      : [8, 11, 12].contains(type)
      ? 'record'
      : 'status',
  'layout': [3, 7, 8, 12].contains(type) ? 'grid' : 'list',
  'repeat': [0, 1, 2, 3, 4, 5, 9, 10].contains(type),
  'items': <RecordData>[],
  'fields': <RecordData>[
    if (type == 3) {'name': 'Autor', 'type': 'text'},
    if (type == 7) ...[
      {'name': 'Instituição', 'type': 'text'},
      {'name': 'Carga horária', 'type': 'number'},
    ],
    if (type == 12) ...[
      {'name': 'Técnica', 'type': 'text'},
      {'name': 'Material', 'type': 'text'},
    ],
  ],
};
RecordData shelfTemplate(RecordData shelf) => {
  for (final k in [
    'title',
    'type',
    'unit',
    'mode',
    'layout',
    'repeat',
    'fields',
    'color',
  ])
    if (shelf[k] != null) k: shelf[k],
};
String dateKey(DateTime d) =>
    '${d.year.toString().padLeft(4, '0')}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
DateTime get collectionToday => AppClock.wallNow().atMidnight;
DateTime? readDate(Object? value) {
  if (value is! String || value.isEmpty) return null;
  try {
    final d = RegExp(r'^\d{4}-\d{2}-\d{2}$').hasMatch(value)
        ? DateTime.parse(value)
        : RegExp(r'^\d{2}-\d{2}-\d{4}$').hasMatch(value)
        ? parseDayKey(value)
        : null;
    if (d == null || (value != dateKey(d) && value != d.dayKey)) return null;
    return d;
  } catch (_) {
    return null;
  }
}

String? canonicalDate(Object? value) {
  final d = readDate(value);
  return d == null || d.isAfter(collectionToday) ? null : dateKey(d);
}

String? firstDate(RecordData item) => canonicalDate(item['firstCompleted']);
String? startDate(RecordData item) => canonicalDate(item['started']);
List<String> repeatDates(RecordData item) =>
    ((item['repeatDates'] as List?) ?? const [])
        .whereType<String>()
        .map(canonicalDate)
        .whereType<String>()
        .toList();
RecordData newItem() => {
  'title': '',
  'state': 0,
  'progress': 0,
  'total': 0,
  'repeatDates': <String>[],
  'repeating': false,
  'schema': 2,
};
void migrateItem(RecordData item) {
  if (item['schema'] == 2) return;
  final logs = rows(
    item,
    'logs',
  ).where((l) => canonicalDate(l['date']) != null).toList();
  // Old installations used DD-MM-YYYY; preserve the original logs as data.
  final starts = logs.map((l) => canonicalDate(l['date'])!).toList()..sort();
  final completions =
      logs
          .where((l) => l['done'] == true)
          .map((l) => canonicalDate(l['date'])!)
          .toList()
        ..sort();
  if (starts.isNotEmpty) item['started'] = starts.first;
  if (completions.isNotEmpty) item['firstCompleted'] = completions.first;
  item['repeatDates'] = completions.skip(1).toList();
  item['repeating'] = false;
  item['schema'] = 2;
}

void migrateShelf(RecordData shelf) {
  if (number(shelf, 'type') == 0 && shelf['unit'] == '%') {
    shelf['unit'] = '';
    shelf['mode'] = 'status';
    for (final item in rows(shelf, 'items')) {
      item.putIfAbsent('legacyProgress', () => number(item, 'progress'));
      item['progress'] = 0;
      item['total'] = 0;
    }
  }
  shelf['mode'] = mode(shelf);
  shelf['layout'] ??= 'list';
  shelf['fields'] = fields(shelf);
  for (final item in rows(shelf, 'items')) {
    migrateItem(item);
    for (final part in itemParts(item)) migrateItem(part);
  }
}

void setItemState(RecordData item, int state, {String? date}) {
  migrateItem(item);
  final day = canonicalDate(date ?? dateKey(collectionToday));
  if (day == null) throw ArgumentError('Invalid or future date');
  if (state < 0 || state > 4) throw ArgumentError('Invalid state');
  if (state == 1 && startDate(item) == null && firstDate(item) == null)
    item['started'] = day;
  if (state == 3) {
    if (firstDate(item) == null) {
      final start = startDate(item);
      if (start != null && day.compareTo(start) < 0)
        throw ArgumentError('Completion before start');
      item['firstCompleted'] = day;
    }
    if (number(item, 'total') > 0) item['progress'] = number(item, 'total');
    item['repeating'] = false;
  }
  item['state'] = state;
}

void setProgress(RecordData item, int progress, {String? date}) {
  migrateItem(item);
  final total = number(item, 'total');
  if (progress < 0 || total > 0 && progress > total)
    throw RangeError('progress');
  if (progress == number(item, 'progress')) return;
  final day = canonicalDate(date ?? dateKey(collectionToday));
  if (day == null) throw ArgumentError('Invalid or future date');
  if (progress > 0 && startDate(item) == null && firstDate(item) == null)
    item['started'] = day;
  if (total > 0 && progress == total)
    setItemState(item, 3, date: day);
  else if (progress > 0 || number(item, 'state') != 0)
    setItemState(item, 1, date: day);
  item['progress'] = progress;
}

bool startRepeat(RecordData item, {String? date}) {
  migrateItem(item);
  if (firstDate(item) == null || item['repeating'] == true) return false;
  final day = canonicalDate(date ?? dateKey(collectionToday));
  if (day == null || day.compareTo(firstDate(item)!) < 0) return false;
  item['repeatDates'] = [...repeatDates(item), day];
  item['repeating'] = true;
  item['progress'] = 0;
  item['state'] = 1;
  return true;
}

void adjustRepeat(RecordData item, int delta, {String? date}) {
  migrateItem(item);
  final first = firstDate(item);
  if (first == null) return;
  final dates = repeatDates(item);
  if (delta > 0) {
    final day = canonicalDate(date ?? dateKey(collectionToday));
    if (day != null && day.compareTo(first) >= 0) dates.add(day);
  } else if (delta < 0 && dates.length > (item['repeating'] == true ? 1 : 0)) {
    dates.removeLast();
  }
  item['repeatDates'] = dates;
}

void moveItem(RecordData item, RecordData from, RecordData to) {
  if (from['unit'] != to['unit'] || mode(from) != mode(to)) {
    item.putIfAbsent('previousProgress', () => number(item, 'progress'));
    item.putIfAbsent('previousTotal', () => number(item, 'total'));
    item['progress'] = 0;
    item['total'] = 0;
  }
  if (isRecord(to)) item['recordDate'] ??= firstDate(item) ?? startDate(item);
  if (isRecord(from) && !isRecord(to) && firstDate(item) == null)
    item['state'] = 0;
  if (hasParts(item)) refreshParts(to, item);
}

class CollectionStats {
  int finishes = 0, replays = 0, active = 0, records = 0;
  final daily = <String, int>{};
  final months = List<int>.filled(12, 0);
  CollectionStats(Iterable<RecordData> shelves, {int? year}) {
    bool inYear(String? date) =>
        date != null && (year == null || readDate(date)?.year == year);
    for (final shelf in shelves.where((s) => s['trash'] != true)) {
      for (final item in rows(
        shelf,
        'items',
      ).where((e) => e['trash'] != true)) {
        migrateItem(item);
        if (isRecord(shelf)) {
          final date = canonicalDate(item['recordDate']);
          if (inYear(date)) {
            records++;
            months[readDate(date)!.month - 1]++;
          }
          continue;
        }
        if (number(item, 'state') == 1) active++;
        final first = firstDate(item);
        if (inYear(first)) {
          finishes++;
          final key = readDate(first)!.dayKey;
          daily[key] = (daily[key] ?? 0) + 1;
        }
        if (repeatable(shelf))
          replays += repeatDates(item).where(inYear).length;
      }
    }
  }
}

/// Parts are embedded in their parent, rather than independent library entries.
List<RecordData> itemParts(RecordData item) => rows(item, 'parts');
bool hasParts(RecordData item) => itemParts(item).isNotEmpty;
String partUnit(RecordData part) => part['unit'] as String? ?? '';
String canonicalUnit(Object? value) =>
    switch (value?.toString().trim().toLowerCase()) {
      'ep' ||
      'episódios' ||
      'episodio' ||
      'episódio' ||
      'episodes' ||
      'episode' => 'ep',
      'ch' || 'capítulos' || 'capítulo' || 'chapters' || 'chapter' => 'ch',
      'p' || 'páginas' || 'página' || 'pages' || 'page' => 'p',
      'lesson' || 'aulas' || 'aula' || 'lessons' => 'lesson',
      _ => value?.toString().trim().toLowerCase() ?? '',
    };
RecordData partShelf(RecordData shelf, RecordData part) => {
  ...shelf,
  'mode': partUnit(part).isEmpty ? 'status' : 'count',
  'unit': partUnit(part),
  'fields': <RecordData>[],
  'repeat': true,
};
RecordData newPart(RecordData shelf) => {
  ...newItem(),
  'kind': '',
  'unit': isCount(shelf) ? shelf['unit'] : '',
};

void setRepeatCount(RecordData item, int count, {String? date}) {
  if (count < 0 || count > 100000) throw RangeError('repeat count');
  final first = firstDate(item);
  if (first == null && count > 0)
    throw ArgumentError('First completion required');
  final d = canonicalDate(date ?? dateKey(collectionToday));
  if (d == null || first != null && d.compareTo(first) < 0)
    throw ArgumentError('Invalid repeat date');
  final dates = repeatDates(item);
  item['repeatDates'] = List<String>.generate(
    count,
    (i) => i < dates.length ? dates[i] : d,
  );
  if (count == 0) item['repeating'] = false;
}

/// Keep an existing item's progress as a first part when adding a continuation.
/// This preserves old dates and repeat counts, avoiding destructive migration.
void addPart(
  RecordData shelf,
  RecordData parent,
  RecordData part, {
  String originalTitle = 'História principal',
}) {
  final list = [...itemParts(parent)];
  if (list.isEmpty &&
      !isRecord(shelf) &&
      (number(parent, 'progress') > 0 ||
          number(parent, 'state') != 0 ||
          firstDate(parent) != null ||
          startDate(parent) != null)) {
    list.add(
      {
        ...copyRecord(parent),
        'title': originalTitle,
        'kind': '',
        'unit': isCount(shelf) ? shelf['unit'] : '',
      }..remove('parts'),
    );
  }
  list.add(part);
  parent['parts'] = list;
  refreshParts(shelf, parent);
}

void refreshParts(RecordData shelf, RecordData parent) {
  final list = itemParts(parent);
  if (list.isEmpty) return;
  if (isRecord(shelf)) return;
  final sameUnit =
      isCount(shelf) &&
      list.every(
        (p) => canonicalUnit(partUnit(p)) == canonicalUnit(shelf['unit']),
      );
  parent['progress'] = sameUnit
      ? list.fold<int>(0, (a, p) => a + number(p, 'progress'))
      : 0;
  parent['total'] = sameUnit && list.every((p) => number(p, 'total') > 0)
      ? list.fold<int>(0, (a, p) => a + number(p, 'total'))
      : 0;
  final starts = list.map(startDate).whereType<String>().toList()..sort();
  if (startDate(parent) == null && starts.isNotEmpty)
    parent['started'] = starts.first;
  if (list.every((p) => number(p, 'state') == 3)) {
    setItemState(parent, 3);
  } else {
    parent['state'] =
        list.any((p) => number(p, 'state') != 0) || firstDate(parent) != null
        ? 1
        : 0;
  }
}

void removePart(RecordData shelf, RecordData parent, int index) {
  final list = [...itemParts(parent)];
  list.removeAt(index);
  parent['parts'] = list;
  if (list.isEmpty && !isRecord(shelf)) {
    parent['progress'] = 0;
    parent['total'] = 0;
    parent['state'] = firstDate(parent) == null ? 0 : 3;
  } else {
    refreshParts(shelf, parent);
  }
}
