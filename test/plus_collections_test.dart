import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/collections/library.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/habits/data/completion.dart';
import 'package:streak/features/rewards/milestones.dart';

void main() {
  test(
    'Migrates legacy logs, keeps first conclusion and counts repetitions',
    () {
      final e = <String, dynamic>{
        'state': 3,
        'total': 100,
        'progress': 100,
        'logs': [
          {'date': '01-01-2025', 'minutes': 25, 'done': true},
          {'date': '02-02-2025', 'minutes': 25, 'done': true},
        ],
      };
      final shelf = newShelf('Games', 0);
      rows(shelf, 'items').add(e);
      migrateShelf(shelf);
      expect(firstDate(e), '2025-01-01');
      expect(repeatDates(e), ['2025-02-02']);
      expect(rows(e, 'logs'), hasLength(2));
      expect(CollectionStats([shelf], year: 2025).finishes, 1);
      expect(CollectionStats([shelf], year: 2025).replays, 1);
      expect(startRepeat(e, date: '2025-03-01'), true);
      expect(startRepeat(e, date: '2025-03-01'), false);
      expect(number(e, 'progress'), 0);
      setItemState(e, 3, date: '2025-03-05');
      expect(firstDate(e), '2025-01-01');
      expect(repeatDates(e), hasLength(2));
      expect(CollectionStats([shelf], year: 2025).finishes, 1);
      expect(CollectionStats([shelf], year: 2025).replays, 2);
    },
  );
  test(
    'Dates are automatic, future dates blocked, and open-ended totals never auto finish',
    () {
      final e = newItem();
      setProgress(e, 1, date: '2025-01-01');
      expect(startDate(e), '2025-01-01');
      setProgress(e, 250, date: '2025-01-02');
      expect(number(e, 'state'), 1);
      expect(firstDate(e), isNull);
      expect(() => setItemState(e, 3, date: '2999-01-01'), throwsArgumentError);
      e['total'] = 251;
      setProgress(e, 251, date: '2025-01-03');
      expect(firstDate(e), '2025-01-03');
      expect(number(e, 'state'), 3);
      expect(startRepeat(e, date: '2025-02-01'), true);
      setProgress(e, 251, date: '2025-02-03');
      expect(firstDate(e), '2025-01-03');
      expect(repeatDates(e), ['2025-02-01']);
    },
  );
  test(
    'Independent collections and reusable templates keep fields without adding conclusions',
    () {
      final shelf = newShelf('Drawings', 12);
      final item = newItem()
        ..addAll({
          'title': 'Sketch',
          'recordDate': '2025-03-01',
          'extra:Técnica': 'Digital',
        });
      rows(shelf, 'items').add(item);
      expect(isRecord(shelf), true);
      final stat = CollectionStats([shelf], year: 2025);
      expect(stat.records, 1);
      expect(stat.months[2], 1);
      expect(stat.finishes, 0);
      expect(shelfTemplate(shelf).containsKey('items'), false);
      expect(fields(shelfTemplate(shelf)), hasLength(2));
      final legacy = <String, dynamic>{
        'type': 0,
        'unit': '%',
        'items': [
          {'state': 1, 'progress': 42, 'total': 100, 'logs': []},
        ],
        'fields': ['Plataforma'],
      };
      migrateShelf(legacy);
      expect(isCount(legacy), false);
      expect(number(rows(legacy, 'items').single, 'legacyProgress'), 42);
      expect(fields(legacy).single['name'], 'Plataforma');
    },
  );
  test(
    'Parts preserve legacy progress, aggregate compatible units and never duplicate conclusions',
    () {
      final shelf = newShelf('Animes', 5);
      final parent = newItem()
        ..['title'] = 'Anime'
        ..['total'] = 12;
      rows(shelf, 'items').add(parent);
      setProgress(parent, 12, date: '2025-01-01');
      final next = newPart(shelf)
        ..['title'] = 'Temporada 2'
        ..['unit'] = 'episódios'
        ..['total'] = 6;
      addPart(shelf, parent, next);
      expect(itemParts(parent), hasLength(2));
      expect(number(parent, 'progress'), 12);
      expect(number(parent, 'total'), 18);
      expect(number(parent, 'state'), 1);
      expect(firstDate(parent), '2025-01-01');
      setProgress(next, 6, date: '2025-02-01');
      refreshParts(shelf, parent);
      expect(number(parent, 'state'), 3);
      expect(CollectionStats([shelf]).finishes, 1);
      expect(firstDate(parent), '2025-01-01');
      expect(startRepeat(next, date: '2025-03-01'), true);
      setRepeatCount(next, 8, date: '2025-03-01');
      expect(number(next, 'progress'), 0);
      expect(repeatDates(next), hasLength(8));
      expect(firstDate(next), '2025-02-01');
      refreshParts(shelf, parent);
      expect(number(parent, 'state'), 1);
      removePart(shelf, parent, 1);
      expect(number(parent, 'state'), 3);
    },
  );
  test('Status-only parts do not create misleading totals', () {
    final shelf = newShelf('Animes', 5);
    final parent = newItem();
    final part = newPart(shelf)..['unit'] = '';
    addPart(shelf, parent, part);
    setItemState(part, 3, date: '2025-01-01');
    refreshParts(shelf, parent);
    expect(number(parent, 'state'), 3);
    expect(number(parent, 'total'), 0);
  });
  test('Repeat daily milestone once per run and preserve best after lapse', () {
    final day = AppClock.today();
    final lapse = day.addDays(-3).dayKey;
    final h = Habit(
      id: 'avoid',
      name: 'Test',
      color: Colors.blue,
      order: 0,
      kind: HabitKind.negative,
      createdAt: day.addDays(-11),
      completions: {lapse: Completion(date: lapse, hour: 9)},
    );
    final m = Milestones(h);
    expect(m.reached[3], hasLength(2));
    expect(m.reached[7], hasLength(1));
    expect(m.current, 3);
    expect(m.best, 8);
  });
}
