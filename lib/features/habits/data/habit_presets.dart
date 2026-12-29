import 'dart:convert';

import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:uuid/uuid.dart';

/// Reusable configurations, not copies of activity history or device files.
class HabitPresets {
  static const storageKey = 'plusHabitPresetsV1';

  static List<Habit> read() {
    final raw = LocalStore.setting(storageKey, '[]');
    return (jsonDecode(raw) as List)
        .map((map) => Habit.fromMap(Map<String, dynamic>.from(map as Map)))
        .toList();
  }

  static Habit configuration(Habit habit, {required String id}) {
    final map = habit.toMap();
    for (final key in [
      'completions', 'vacations', 'pastRestDays', 'missReasons', 'pastGoals',
      'archivedAt', 'period', 'pastReads', 'bookSince', 'bookSkip', 'bookStart',
      'readsBefore', 'coverPath', 'bookCoverPath', 'soundUri', 'soundName',
      'todoLink', 'scheduleStart', 'autoZeroDay',
    ]) {
      map.remove(key);
    }
    map['id'] = id;
    map['createdAt'] = AppClock.today().toIso8601String();
    if (habit.autoZeroDay > 0) map['autoZeroDay'] = AppClock.today().epochDay;
    return Habit.fromMap(map);
  }

  static Future<void> save(Habit draft, {String? id}) async {
    final presets = read();
    final item = configuration(draft, id: id ?? const Uuid().v4());
    final index = presets.indexWhere((preset) => preset.id == item.id);
    if (index < 0) {
      presets.add(item);
    } else {
      presets[index] = item;
    }
    await _write(presets);
  }

  static Future<void> remove(String id) =>
      _write(read().where((preset) => preset.id != id).toList());

  static Future<void> restore(Habit preset) async {
    final presets = read();
    if (presets.any((item) => item.id == preset.id)) return;
    await _write([...presets, preset]);
  }

  static Future<void> _write(List<Habit> presets) => LocalStore.writeSetting(
        storageKey, jsonEncode(presets.map((preset) => preset.toMap()).toList()),
      );
}
