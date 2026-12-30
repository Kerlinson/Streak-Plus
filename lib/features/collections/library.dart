import 'package:streak/core/extensions/date_extensions.dart';

typedef RecordData = Map<String, dynamic>;
const libraryKey = 'plusCollectionsV1';
const templates = [
  ('Jogos', 'Games', '%'),
  ('Filmes', 'Movies', ''),
  ('Séries', 'Shows', 'ep'),
  ('Livros', 'Books', 'p'),
  ('Mangás', 'Manga', 'ch'),
  ('Animes', 'Anime', 'ep'),
  ('Cursos', 'Courses', 'lesson'),
  ('Certificados', 'Certificates', ''),
  ('Memórias', 'Memories', ''),
  ('Audiolivros', 'Audiobooks', 'min'),
  ('Podcasts', 'Podcasts', 'ep'),
  ('Personalizada', 'Custom', ''),
];
RecordData newShelf(String title, int type) => {
  'title': title,
  'type': type,
  'unit': templates[type].$3,
  'items': [],
  'fields': [],
};
List<RecordData> rows(RecordData data, String key) =>
    (data[key] as List).cast<RecordData>();
int number(RecordData row, String key) => row[key] as int? ?? 0;

void logSession(
  RecordData item, {
  required String date,
  required int minutes,
  required int progress,
  required bool finish,
}) {
  if (item['state'] == 3) throw StateError('Start another run first');
  final total = number(item, 'total');
  if (minutes < 0 || progress < 0 || (total > 0 && progress > total))
    throw RangeError('progress');
  final done = finish || total > 0 && progress == total;
  final next = done && total > 0 ? total : progress;
  rows(item, 'logs').add({
    'date': date,
    'minutes': minutes,
    'before': number(item, 'progress'),
    'state': item['state'],
    'after': next,
    'done': done,
  });
  item['progress'] = next;
  item['state'] = done ? 3 : 1;
}

void restart(RecordData item) {
  if (item['state'] != 3) return;
  item['progress'] = 0;
  item['state'] = 1;
}

void undoLog(RecordData item) {
  final events = rows(item, 'logs');
  if (events.isEmpty) return;
  final last = events.removeLast();
  item['state'] = last['state'];
  item['progress'] = last['before'];
}

class CollectionStats {
  int minutes = 0, distinct = 0, finishes = 0, replays = 0, sessions = 0;
  final daily = <String, int>{};
  CollectionStats(Iterable<RecordData> items, {DateTime? since}) {
    for (final item in items) {
      bool seen = false, inRange = false;
      for (final log in rows(item, 'logs')) {
        final String day = log['date'];
        final done = log['done'] == true;
        if (since == null || day.compareTo(since.dayKey) >= 0) {
          minutes += number(log, 'minutes');
          sessions++;
          daily[day] = (daily[day] ?? 0) + 1;
          if (done) {
            if (!inRange) distinct++;
            if (seen) replays++;
            finishes++;
            inRange = true;
          }
        }
        if (done) seen = true;
      }
    }
  }
}
