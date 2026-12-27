import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/habits/data/category.dart';
import 'package:streak/features/habits/data/category_color.dart';
import 'package:streak/features/habits/data/habit_presets.dart';
import 'package:streak/features/rewards/rewards.dart';

import 'support/app_harness.dart';

void main() {
  useEmptyStore();

  test('preset is reusable without copying history, links or files', () async {
    final habit = testHabit(id: 'source', name: 'Read',
      done: [AppClock.today()]).copyWith(todoLink: 'task', coverPath: 'photo');
    await HabitPresets.save(habit);
    await coldStart();
    final preset = HabitPresets.read().single;
    expect(preset.id, isNot(habit.id));
    expect(preset.completions, isEmpty);
    expect(preset.todoLink, isEmpty);
    expect(preset.coverPath, isEmpty);
    await HabitPresets.save(preset.copyWith(name: 'New name'), id: preset.id);
    final edited = HabitPresets.read().single;
    expect(edited.name, 'New name');
    await HabitPresets.remove(edited.id);
    expect(HabitPresets.read(), isEmpty);
    await HabitPresets.restore(edited);
    expect(HabitPresets.read().single.name, 'New name');
  });

  test('category following never modifies manually chosen colors', () {
    final category = Category(id: 'a', name: 'Study', color: Colors.red);
    final habit = testHabit(id:'h', name:'Read', category:'Study');
    expect(followCategoryColor(habit, [category]), same(habit));
    final following = habit.copyWith(followCategory: true);
    expect(followCategoryColor(following, [category]).color, Colors.red);
    expect(followCategoryColor(following, []), same(following));
  });

  test('undo refuses to overwrite more recent rewards data', () async {
    final book = Rewards.load()..enabled = true;
    await book.save();
    final original = Rewards.raw;
    final changed = Rewards.load()..enabled = false;
    await changed.save();
    final deletion = Rewards.raw;
    expect(await Rewards.undoDeletion(original, deletion), isTrue);
    expect(Rewards.load().enabled, isTrue);
    expect(await Rewards.undoDeletion(original, deletion), isFalse);
  });
}
