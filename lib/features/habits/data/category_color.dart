import 'package:streak/features/habits/data/category.dart';
import 'package:streak/features/habits/data/habit.dart';

/// A manually chosen color is never overwritten by category synchronization.
Habit followCategoryColor(Habit habit, Iterable<Category> categories) {
  if (!habit.followCategory || habit.category.isEmpty) return habit;
  for (final category in categories) {
    if (category.name != habit.category) continue;
    return habit.color == category.color
        ? habit : habit.copyWith(color: category.color);
  }
  return habit;
}
