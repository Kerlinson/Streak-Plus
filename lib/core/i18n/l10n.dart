import 'package:flutter/widgets.dart';
import 'package:streak/features/habits/state/categories_controller.dart';
import 'package:streak/l10n/app_localizations.dart';

export 'package:streak/l10n/app_localizations.dart';

extension L10nExtension on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);

  String iconGroup(String name) => switch (name) {
        'Fitness' => l10n.icon_group_fitness,
        'Study' => l10n.icon_group_study,
        'Home' => l10n.icon_group_home,
        'Mind' => l10n.icon_group_mind,
        'Food' => l10n.icon_group_food,
        'Work' => l10n.icon_group_work,
        'Social' => l10n.icon_group_social,
        'Finance' => l10n.icon_group_finance,
        'Nature' => l10n.icon_group_nature,
        'Tech' => l10n.icon_group_tech,
        'Art' => l10n.icon_group_art,
        _ => name,
      };

  String categoryLabel(String name) {
    if (CategoriesController.ownNames.contains(name)) return name;
    return switch (name) {
        'Health' => l10n.category_health,
        'Fitness' => l10n.category_fitness,
        'Mindfulness' => l10n.category_mindfulness,
        'Productivity' => l10n.category_productivity,
        'Learning' => l10n.category_learning,
        'Finance' => l10n.category_finance,
        _ => name,
      };
  }
}
