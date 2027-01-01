import 'package:streak/core/widgets/app_search_field.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/express/express_surface.dart';
import 'package:streak/core/express/express_switch.dart';
import 'package:streak/core/extensions/inset_extensions.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/core/shortcuts/app_shortcuts.dart';
import 'package:streak/core/utils/app_dirs.dart';
import 'package:streak/core/widgets/number_keypad_dialog.dart';
import 'package:streak/core/widgets/return_top.dart';
import 'package:streak/core/widgets/top_fade.dart';
import 'package:streak/features/desk_island/desk_island_host.dart';
import 'package:streak/features/habits/widgets/mark_confirmation.dart';
import 'package:streak/features/habits/widgets/quant_preset_grid.dart';
import 'package:streak/features/settings/pages/quotes_page.dart';
import 'package:streak/features/settings/settings_actions.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'package:streak/features/settings/widgets/minimal_settings_widgets.dart';
import 'package:streak/features/settings/widgets/settings_rows.dart';
import 'package:streak/features/settings/widgets/settings_sheets.dart';
import 'package:streak/features/todos/widgets/todo_cleanup.dart';

// One catalogue of settings for all three presentation styles. The original
// controllers and callbacks remain the only source of persisted values.
class _Preference {
  const _Preference(this.id, this.title, this.row, {this.subtitle});
  factory _Preference.fromRow(String id, Widget row) => switch (row) {
    SettingRow r => _Preference(id, r.title, r, subtitle: r.subtitle),
    NavRow r => _Preference(id, r.title, r, subtitle: r.subtitle),
    PickerRow r => _Preference(id, r.title, r, subtitle: r.subtitle),
    _ => throw ArgumentError('Unknown preference row'),
  };
  final String id, title;
  final String? subtitle;
  final Widget row;
}

class _Category {
  const _Category(this.id, this.title, this.icon, this.items);
  final String id, title;
  final IconData icon;
  final List<_Preference> items;
}

List<_Category> _catalogue(BuildContext context) {
  final settings = context.watch<SettingsController>();
  final original = [
    _Category('general', context.l10n.prefs_general, LucideIcons.settings, [
      _Preference.fromRow(
        'language',
        PickerRow(
          icon: LucideIcons.languages,
          title: context.l10n.language,
          subtitle: context.l10n.language_sub,
          value: SettingsActions.languageLabel(context, settings.localeCode),
          onTap: () => showLanguageSheet(context),
        ),
      ),
      _Preference.fromRow(
        'week_starts_on',
        SettingRow(
          icon: LucideIcons.calendarDays,
          title: context.l10n.week_starts_on,
          subtitle: context.l10n.week_start_sub,
          trailing: Segmented(
            options: [context.l10n.mon, context.l10n.sat, context.l10n.sun],
            index: switch (settings.weekStart) {
              6 => 1,
              7 => 2,
              _ => 0,
            },
            onChanged: (i) => SettingsActions.setWeekStart(context, switch (i) {
              1 => 6,
              2 => 7,
              _ => 1,
            }),
          ),
        ),
      ),
      _Preference.fromRow(
        'day_start',
        NavRow(
          icon: LucideIcons.moon,
          title: context.l10n.day_start,
          subtitle: context.l10n.day_start_sub,
          value: SettingsActions.dayStartLabels(context)[settings.dayCutoff],
          onTap: () => showOptionSheet(
            context,
            title: context.l10n.day_start,
            options: SettingsActions.dayStartLabels(context),
            index: settings.dayCutoff,
            onSelected: settings.setDayCutoff,
          ),
        ),
      ),
      if (!isMobile)
        _Preference.fromRow(
          'shortcuts_title',
          NavRow(
            icon: LucideIcons.keyboard,
            title: context.l10n.shortcuts_title,
            subtitle: context.l10n.shortcuts_sub,
            onTap: AppShortcuts.showHelp,
          ),
        ),
    ]),
    _Category('today', context.l10n.today, LucideIcons.house, [
      _Preference.fromRow(
        'start_view',
        NavRow(
          icon: LucideIcons.house,
          title: context.l10n.start_view,
          subtitle: context.l10n.start_view_sub,
          value: SettingsActions.startViewLabels(context)[settings.startView],
          onTap: () => showOptionSheet(
            context,
            title: context.l10n.start_view,
            options: SettingsActions.startViewLabels(context),
            index: settings.startView,
            onSelected: settings.setStartView,
          ),
        ),
      ),
      _Preference.fromRow(
        'sort_completed_last',
        SettingRow(
          icon: LucideIcons.arrowDownWideNarrow,
          title: context.l10n.sort_completed_last,
          subtitle: context.l10n.sort_completed_last_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.sortCompletedLast ? 1 : 0,
            onChanged: (i) => settings.setSortCompletedLast(i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'today_only',
        SettingRow(
          icon: LucideIcons.calendarCheck,
          title: context.l10n.today_only,
          subtitle: context.l10n.today_only_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.todayOnly ? 1 : 0,
            onChanged: (i) => settings.setTodayOnly(i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'hide_done',
        SettingRow(
          icon: LucideIcons.listChecks,
          title: context.l10n.hide_done,
          subtitle: context.l10n.hide_done_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.hideDone ? 1 : 0,
            onChanged: (i) => settings.setHideDone(i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'past_first',
        SettingRow(
          icon: LucideIcons.history,
          title: context.l10n.past_first,
          subtitle: context.l10n.past_first_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.pastFirst ? 1 : 0,
            onChanged: (i) => settings.setPastFirst(i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'today_progress_option',
        SettingRow(
          icon: LucideIcons.chartPie,
          title: context.l10n.today_progress_option,
          subtitle: context.l10n.today_progress_option_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.showTodayProgress ? 1 : 0,
            onChanged: (i) => settings.setShowTodayProgress(i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'today_week_strip',
        SettingRow(
          icon: LucideIcons.calendarRange,
          title: context.l10n.today_week_strip,
          subtitle: context.l10n.today_week_strip_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.todayWeekStrip ? 1 : 0,
            onChanged: (i) => settings.setTodayWeekStrip(i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'swipe_cards',
        SettingRow(
          icon: LucideIcons.moveHorizontal,
          title: context.l10n.swipe_cards,
          subtitle: context.l10n.swipe_cards_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.swipeCards ? 1 : 0,
            onChanged: (i) => settings.setSwipeCards(i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'card_activity',
        SettingRow(
          icon: LucideIcons.layoutGrid,
          title: context.l10n.card_activity,
          subtitle: context.l10n.card_activity_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.cardActivity ? 1 : 0,
            onChanged: (i) => settings.setCardActivity(i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'quotes',
        NavRow(
          icon: LucideIcons.quote,
          title: context.l10n.quotes,
          subtitle: context.l10n.quotes_sub,
          onTap: () => AppNavigator.push(const QuotesPage()),
        ),
      ),
    ]),
    _Category('habits', context.l10n.prefs_habits, LucideIcons.activity, [
      _Preference(
        'presets',
        context.l10n.plus_presets,
        const PresetPreferences(),
      ),
      _Preference(
        'auto_category',
        context.l10n.plus_prefs_auto_category,
        _StoredToggle(
          setting: 'plusAutoCategory',
          title: context.l10n.plus_prefs_auto_category,
          icon: LucideIcons.folder,
          initial: true,
        ),
      ),
      _Preference(
        'auto_color',
        context.l10n.plus_prefs_auto_color,
        _StoredToggle(
          setting: 'plusAutoColor',
          title: context.l10n.plus_prefs_auto_color,
          icon: LucideIcons.palette,
          initial: true,
        ),
      ),
      _Preference(
        'in_category',
        context.l10n.plus_prefs_in_category,
        _StoredToggle(
          setting: 'plusInCategory',
          title: context.l10n.plus_prefs_in_category,
          icon: LucideIcons.eye,
          initial: false,
        ),
      ),
      _Preference.fromRow(
        'just_tracking_option',
        SettingRow(
          icon: LucideIcons.activity,
          title: context.l10n.just_tracking_option,
          subtitle: context.l10n.just_tracking_option_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.trackingOption ? 1 : 0,
            onChanged: (i) => settings.setTrackingOption(i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'difficulty_option',
        SettingRow(
          icon: LucideIcons.mountain,
          title: context.l10n.difficulty_option,
          subtitle: context.l10n.difficulty_option_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.difficultyOption ? 1 : 0,
            onChanged: (i) => settings.setDifficultyOption(i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'vacation_all',
        SettingRow(
          icon: LucideIcons.palmtree,
          title: context.l10n.vacation_all,
          subtitle: context.l10n.vacation_all_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.vacationAll ? 1 : 0,
            onChanged: (i) => SettingsActions.setVacationAll(context, i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'second_chances',
        SettingRow(
          icon: LucideIcons.heartHandshake,
          title: context.l10n.second_chances,
          subtitle: context.l10n.second_chances_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.secondChances ? 1 : 0,
            onChanged: (i) => SettingsActions.setSecondChances(context, i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'quiet_when_done',
        SettingRow(
          icon: LucideIcons.bellOff,
          title: context.l10n.quiet_when_done,
          subtitle: context.l10n.quiet_when_done_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.quietWhenDone ? 1 : 0,
            onChanged: (i) =>
                SettingsActions.toggleQuietWhenDone(context, i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'streak_alerts',
        SettingRow(
          icon: LucideIcons.trophy,
          title: context.l10n.streak_alerts,
          subtitle: context.l10n.streak_alerts_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.streakAlerts ? 1 : 0,
            onChanged: (i) => settings.setStreakAlerts(i == 1),
          ),
        ),
      ),
    ]),
    _Category('tasks', context.l10n.todos, LucideIcons.listChecks, [
      _Preference.fromRow(
        'todos',
        SettingRow(
          icon: LucideIcons.listChecks,
          title: context.l10n.todos,
          subtitle: context.l10n.todos_enable_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.todosEnabled ? 1 : 0,
            onChanged: (i) => settings.setTodosEnabled(i == 1),
          ),
        ),
      ),
      if (settings.todosEnabled)
        _Preference.fromRow(
          'smart_titles',
          SettingRow(
            icon: LucideIcons.wandSparkles,
            title: context.l10n.smart_titles,
            subtitle: context.l10n.smart_titles_sub,
            trailing: Segmented(
              options: [context.l10n.off, context.l10n.on],
              index: settings.smartTitles ? 1 : 0,
              onChanged: (i) => settings.setSmartTitles(i == 1),
            ),
          ),
        ),
      if (settings.todosEnabled)
        _Preference.fromRow(
          'protect_completed_today',
          SettingRow(
            icon: LucideIcons.shieldCheck,
            title: context.l10n.plus_protect_completed,
            subtitle: context.l10n.plus_protect_completed_hint,
            trailing: Segmented(
              options: [context.l10n.off, context.l10n.on],
              index: settings.protectCompletedToday ? 1 : 0,
              onChanged: (i) => settings.setProtectCompletedToday(i == 1),
            ),
          ),
        ),
      if (settings.todosEnabled)
        _Preference(
          'cleanup',
          context.l10n.plus_cleanup,
          const TodoCleanupTile(),
          subtitle: context.l10n.plus_cleanup_hint,
        ),
    ]),
    _Category(
      'agenda',
      context.l10n.plus_prefs_agenda,
      LucideIcons.calendarDays,
      [
        _Preference.fromRow(
          'plan_day',
          PickerRow(
            icon: LucideIcons.calendarClock,
            title: context.l10n.plan_day,
            subtitle: context.l10n.plan_day_sub,
            value: SettingsActions.planOptions(context)[settings.planChoice],
            onTap: () => SettingsActions.pickPlan(context),
          ),
        ),
      ],
    ),
    _Category('focus', context.l10n.focus, LucideIcons.timer, [
      _Preference.fromRow(
        'focus',
        SettingRow(
          icon: LucideIcons.timer,
          title: context.l10n.focus,
          subtitle: context.l10n.focus_enable_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.focusEnabled ? 1 : 0,
            onChanged: (i) => settings.setFocusEnabled(i == 1),
          ),
        ),
      ),
      if (settings.focusEnabled)
        _Preference.fromRow(
          'focus_daily_goal',
          PickerRow(
            icon: LucideIcons.target,
            title: context.l10n.focus_daily_goal,
            subtitle: context.l10n.focus_daily_goal_sub,
            value: settings.focusDailyGoal == 0
                ? context.l10n.off
                : context.l10n.minutes_short('${settings.focusDailyGoal}'),
            onTap: () async {
              final value = await showNumberKeypadDialog(
                context,
                title: context.l10n.focus_daily_goal,
                value: settings.focusDailyGoal.toDouble(),
                unit: context.l10n.unit_min_short,
                min: 0,
              );
              if (value != null) {
                settings.setFocusDailyGoal(value.round());
              }
            },
          ),
        ),
    ]),
    _Category('statistics', context.l10n.statistics, LucideIcons.chartPie, [
      _Preference.fromRow(
        'heatmap_path',
        SettingRow(
          icon: LucideIcons.route,
          title: context.l10n.heatmap_path,
          subtitle: context.l10n.heatmap_path_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.heatmapPath ? 1 : 0,
            onChanged: (i) => settings.setHeatmapPath(i == 1),
          ),
        ),
      ),
      _Preference.fromRow(
        'heatmap_rolling',
        SettingRow(
          icon: LucideIcons.calendarRange,
          title: context.l10n.heatmap_rolling,
          subtitle: context.l10n.heatmap_rolling_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.heatmapRolling ? 1 : 0,
            onChanged: (i) => settings.setHeatmapRolling(i == 1),
          ),
        ),
      ),
    ]),
    _Category(
      'interactions',
      context.l10n.plus_prefs_interactions,
      LucideIcons.sparkles,
      [
        _Preference.fromRow(
          'celebration',
          NavRow(
            icon: LucideIcons.sparkles,
            title: context.l10n.celebration,
            subtitle: context.l10n.celebration_sub,
            value: SettingsActions.celebrationLabels(
              context,
            )[settings.celebration.index],
            onTap: () => showOptionSheet(
              context,
              title: context.l10n.celebration,
              options: SettingsActions.celebrationLabels(context),
              index: settings.celebration.index,
              onSelected: settings.setCelebration,
            ),
          ),
        ),
        _Preference.fromRow(
          'check_sound',
          SettingRow(
            icon: LucideIcons.volume2,
            title: context.l10n.check_sound,
            subtitle: context.l10n.check_sound_sub,
            trailing: Segmented(
              options: [context.l10n.off, context.l10n.on],
              index: settings.checkSound ? 1 : 0,
              onChanged: (i) => settings.setCheckSound(i == 1),
            ),
          ),
        ),
        _Preference(
          'mark',
          context.l10n.plus_prefs_mark,
          const MarkPreference(),
        ),
        _Preference.fromRow(
          'confirm_undo',
          SettingRow(
            icon: LucideIcons.shieldCheck,
            title: context.l10n.confirm_undo,
            subtitle: context.l10n.confirm_undo_sub,
            trailing: Segmented(
              options: [context.l10n.off, context.l10n.on],
              index: settings.confirmUndo ? 1 : 0,
              onChanged: (i) => settings.setConfirmUndo(i == 1),
            ),
          ),
        ),
        _Preference(
          'delete',
          context.l10n.plus_prefs_delete,
          const _DeletionDuration(),
          subtitle: context.l10n.plus_prefs_delete_sub,
        ),
      ],
    ),
    _Category('features', context.l10n.prefs_features, LucideIcons.layoutGrid, [
      _Preference.fromRow(
        'notes',
        SettingRow(
          icon: LucideIcons.notebookPen,
          title: context.l10n.notes,
          subtitle: context.l10n.notes_enable_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.notesEnabled ? 1 : 0,
            onChanged: (i) => settings.setNotesEnabled(i == 1),
          ),
        ),
      ),
    ]),
    if (DeskIslandHost.supported)
      _Category(
        'desktop',
        context.l10n.plus_prefs_desktop,
        LucideIcons.monitor,
        [
          if (DeskIslandHost.supported)
            _Preference.fromRow(
              'desk_island',
              SettingRow(
                icon: LucideIcons.panelTopOpen,
                title: context.l10n.desk_island,
                subtitle: context.l10n.desk_island_sub,
                trailing: Segmented(
                  options: [context.l10n.off, context.l10n.on],
                  index: settings.deskIsland ? 1 : 0,
                  onChanged: (i) => settings.setDeskIsland(i == 1),
                ),
              ),
            ),
          if (DeskIslandHost.supported)
            _Preference.fromRow(
              'tray_minimize',
              SettingRow(
                icon: LucideIcons.minimize2,
                title: context.l10n.tray_minimize,
                subtitle: context.l10n.tray_minimize_sub,
                trailing: Segmented(
                  options: [context.l10n.off, context.l10n.on],
                  index: settings.minimizeToTray ? 1 : 0,
                  onChanged: (i) => settings.setMinimizeToTray(i == 1),
                ),
              ),
            ),
          if (DeskIslandHost.supported)
            _Preference.fromRow(
              'start_with_windows',
              SettingRow(
                icon: LucideIcons.power,
                title: context.l10n.start_with_windows,
                subtitle: context.l10n.start_with_windows_sub,
                trailing: Segmented(
                  options: [context.l10n.off, context.l10n.on],
                  index: settings.startWithWindows ? 1 : 0,
                  onChanged: (i) => settings.setStartWithWindows(i == 1),
                ),
              ),
            ),
        ],
      ),
    _Category('privacy', context.l10n.prefs_privacy, LucideIcons.shieldCheck, [
      _Preference.fromRow(
        'app_lock',
        SettingRow(
          icon: LucideIcons.fingerprint,
          title: context.l10n.app_lock,
          subtitle: context.l10n.app_lock_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.appLock ? 1 : 0,
            onChanged: (i) => SettingsActions.toggleAppLock(context, i == 1),
          ),
        ),
      ),
      if (settings.appLock)
        _Preference.fromRow(
          'app_lock_delay',
          NavRow(
            icon: LucideIcons.timer,
            title: context.l10n.app_lock_delay,
            subtitle: context.l10n.app_lock_delay_sub,
            value: SettingsActions.appLockDelayLabels(
              context,
            )[SettingsActions.appLockDelayIndex(settings.appLockDelay)],
            onTap: () => showOptionSheet(
              context,
              title: context.l10n.app_lock_delay,
              options: SettingsActions.appLockDelayLabels(context),
              index: SettingsActions.appLockDelayIndex(settings.appLockDelay),
              onSelected: (i) =>
                  settings.setAppLockDelay(SettingsActions.appLockDelays[i]),
            ),
          ),
        ),
      if (settings.appLock && hasBiometricLock)
        _Preference.fromRow(
          'app_lock_method',
          NavRow(
            icon: LucideIcons.keyRound,
            title: context.l10n.app_lock_method,
            value: settings.appLockMode == 1
                ? context.l10n.pin_lock
                : context.l10n.app_lock_biometric,
            onTap: () => SettingsActions.chooseLockMethod(context),
          ),
        ),
      if (settings.appLock && settings.appLockMode == 1)
        _Preference.fromRow(
          'pin_change',
          NavRow(
            icon: LucideIcons.pencil,
            title: context.l10n.pin_change,
            subtitle: context.l10n.pin_lock_sub,
            onTap: SettingsActions.changePin,
          ),
        ),
    ]),
  ];
  final t = context.l10n;
  List<_Preference> items(List<String> ids) => [
    for (final id in ids)
      for (final group in original.where((g) => g.id == id))
        ...group.items,
  ];
  return [
    _Category('general', t.prefs_general, LucideIcons.settings, items(['general','features','privacy','desktop'])),
    _Category('display', t.plus_prefs_display, LucideIcons.eye, items(['today','agenda','statistics'])),
    _Category('habits', t.prefs_habits, LucideIcons.activity, items(['habits'])),
    _Category('tasks_focus', t.plus_prefs_tasks_focus, LucideIcons.listChecks, items(['tasks','focus'])),
    _Category('interactions', t.plus_prefs_interactions, LucideIcons.sparkles, items(['interactions'])),
  ];
}

String _fold(String input) {
  var text = input.toLowerCase().trim();
  const accents = {
    'áàãâä': 'a',
    'éèêë': 'e',
    'íìîï': 'i',
    'óòõôö': 'o',
    'úùûü': 'u',
    'ç': 'c',
    'ñ': 'n',
  };
  for (final entry in accents.entries) {
    text = text.replaceAll(RegExp('[${entry.key}]'), entry.value);
  }
  return text;
}

Widget _styledRow(BuildContext context, Widget row) {
  final settings = context.watch<SettingsController>();
  if (!settings.isExpressStyle && !settings.isMinimalStyle) return row;
  Widget nav(
    IconData icon,
    String title,
    String? subtitle,
    String? value,
    VoidCallback onTap,
  ) => settings.isExpressStyle
      ? ExpressTile(
          icon: icon,
          title: title,
          subtitle: subtitle,
          value: value,
          onTap: onTap,
        )
      : SoftRow(
          icon: icon,
          title: title,
          subtitle: subtitle,
          value: value,
          onTap: onTap,
        );
  if (row is NavRow) {
    return nav(row.icon, row.title, row.subtitle, row.value, row.onTap);
  }
  if (row is PickerRow) {
    return nav(row.icon, row.title, row.subtitle, row.value, row.onTap);
  }
  if (row is SettingRow && row.trailing is Segmented) {
    final choices = row.trailing as Segmented;
    final binary = choices.options.length == 2;
    final VoidCallback tap = () => showOptionSheet(
      context,
      title: row.title,
      description: row.subtitle,
      headingIcon: row.icon,
      options: choices.options,
      index: choices.index,
      onSelected: choices.onChanged,
    );
    final Widget result;
    if (binary) {
      void change(bool value) => choices.onChanged(value ? 1 : 0);
      result = settings.isExpressStyle
          ? ExpressTile(
              icon: row.icon,
              title: row.title,
              subtitle: row.subtitle,
              trailing: ExpressSwitch(
                value: choices.index == 1,
                onChanged: change,
              ),
            )
          : SoftRow(
              icon: row.icon,
              title: row.title,
              subtitle: row.subtitle,
              trailing: Switch(value: choices.index == 1, onChanged: change),
            );
    } else {
      result = nav(
        row.icon,
        row.title,
        row.subtitle,
        choices.options[choices.index],
        tap,
      );
    }
    return row.enabled
        ? result
        : IgnorePointer(child: Opacity(opacity: .45, child: result));
  }
  return row;
}

Widget _group(BuildContext context, List<Widget> rows) {
  final settings = context.watch<SettingsController>();
  if (settings.isExpressStyle) return ExpressGroup(children: rows);
  if (settings.isMinimalStyle) return SoftCard(children: rows);
  return Card(
    child: Column(
      children: [
        for (var i = 0; i < rows.length; i++) ...[
          if (i > 0) settingsDivider(context),
          rows[i],
        ],
      ],
    ),
  );
}

Widget _navigationRow(
  BuildContext context, {
  required IconData icon,
  required String title,
  String? subtitle,
  required VoidCallback onTap,
}) {
  // Use the theme's row surfaces, with a visible description in the index.
  final settings = context.watch<SettingsController>();
  if (settings.isExpressStyle) {
    return ExpressTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      onTap: onTap,
    );
  }
  return ListTile(
    key: ValueKey('preferences-link-$title'),
    leading: IconBadge(icon: icon),
    title: Text(title, style: const TextStyle(fontWeight: FontWeight.w600)),
    subtitle: subtitle == null
        ? null
        : Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis),
    trailing: const Icon(LucideIcons.chevronRight, size: 18),
    onTap: onTap,
  );
}

class PreferencesPage extends StatefulWidget {
  const PreferencesPage({super.key});
  @override
  State<PreferencesPage> createState() => _PreferencesPageState();
}

class _PreferencesPageState extends State<PreferencesPage> {
  final _search = TextEditingController();
  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _open(_Category category, [String? target]) {
    FocusScope.of(context).unfocus();
    AppNavigator.push(
      _PreferenceCategoryPage(categoryId: category.id, target: target),
    );
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final catalogue = _catalogue(context);
    final query = _fold(_search.text);
    final rows = <Widget>[];
    if (query.isEmpty) {
      for (final category in catalogue) {
        rows.add(
          _navigationRow(
            context,
            icon: category.icon,
            title: category.title,
            onTap: () => _open(category),
          ),
        );
      }
    } else {
      final words = query.split(RegExp(r'\s+'));
      final matches = <(_Category, _Preference, int)>[];
      for (final category in catalogue) {
        for (final item in category.items) {
          final title = _fold(item.title);
          final categoryName = _fold(category.title);
          final description = _fold(item.subtitle ?? '');
          final rank = title == query ? 0
            : words.every(title.contains) ? 1
            : words.every(categoryName.contains) ? 2
            : query.length > 1 && words.every((word) => '$title $description'.contains(word)) ? 3 : -1;
          if (rank >= 0) matches.add((category, item, rank));
        }
      }
      matches.sort((a,b) => a.$3.compareTo(b.$3));
      for (final (category, item, _) in matches) {
        final row = item.row;
        final icon = switch (row) {
          SettingRow r => r.icon,
          NavRow r => r.icon,
          PickerRow r => r.icon,
          _ => category.icon,
        };
        rows.add(_navigationRow(context, icon: icon, title: item.title,
          subtitle: category.title, onTap: () => _open(category, item.id)));
      }
    }
    return Scaffold(
      appBar: AppBar(title: Text(t.preferences)),
      body: SafeArea(
        top: false,
        child: Column(
          children: [
            Padding(
              padding: context.pagePadding(16, 8, 16, 8),
              child: AppSearchField(
                key: const ValueKey('preferences-search'),
                controller: _search, hint: t.plus_prefs_search,
                onChanged: (_) => setState(() {}),
              ),
            ),
            Expanded(
              child: ReturnTop(
                bottom: 12,
                child: ScrollTopFade(
                  child: ListView(
                    keyboardDismissBehavior:
                        ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: context.pagePadding(16, 4, 16, 72),
                    children: [
                      if (rows.isEmpty)
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Center(child: Text(t.todo_search_empty)),
                        )
                      else
                        _group(context, rows),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PreferenceCategoryPage extends StatefulWidget {
  const _PreferenceCategoryPage({required this.categoryId, this.target});
  final String categoryId;
  final String? target;
  @override
  State<_PreferenceCategoryPage> createState() =>
      _PreferenceCategoryPageState();
}

class _PreferenceCategoryPageState extends State<_PreferenceCategoryPage>
    with SingleTickerProviderStateMixin {
  final _targetKey = GlobalKey();
  bool _didScroll = false;
  late final _pulse = AnimationController(
    vsync: this, duration: const Duration(milliseconds: 1320),
  );

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final category = _catalogue(
      context,
    ).firstWhere((c) => c.id == widget.categoryId);
    if (!_didScroll && widget.target != null) {
      _didScroll = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final target = _targetKey.currentContext;
        if (mounted && target != null) {
          Scrollable.ensureVisible(target, alignment: .12);
          if (!MediaQuery.disableAnimationsOf(context) && context.read<SettingsController>().animations) {
            _pulse.forward(from: 0);
          }
        }
      });
    }
    final t = context.l10n;
    // Subsections keep larger categories easy to scan, without more routes.
    final boundaries = switch (category.id) {
      'general' => {'language': t.prefs_general, 'notes': t.prefs_features, 'app_lock': t.prefs_privacy, 'desk_island': t.plus_prefs_desktop},
      'display' => {'start_view': t.today, 'swipe_cards': t.prefs_cards, 'plan_day': t.plus_prefs_agenda, 'heatmap_path': t.statistics},
      'tasks_focus' => {'todos': t.todos, 'focus': t.focus},
      'habits' => {
        'presets': t.plus_prefs_creation,
        'just_tracking_option': t.plus_prefs_behavior,
        'second_chances': t.plus_prefs_tracking,
      },
      'interactions' => {
        'celebration': t.plus_prefs_completion,
        'mark': t.plus_prefs_notices,
      },
      _ => <String, String>{},
    };
    final groups = <Widget>[];
    var rows = <Widget>[];
    void flush() {
      if (rows.isNotEmpty) {
        groups.add(_group(context, rows));
        rows = [];
      }
    }

    for (final item in category.items) {
      final heading = boundaries[item.id];
      if (heading != null) {
        flush();
        if (groups.isNotEmpty) groups.add(const SizedBox(height: 16));
        groups.add(
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 6, 4, 8),
            child: Text(heading, style: Theme.of(context).textTheme.titleSmall),
          ),
        );
      }
      rows.add(
        KeyedSubtree(
          key: item.id == widget.target ? _targetKey : ValueKey(item.id),
          child: item.id == widget.target ? AnimatedBuilder(
            animation: _pulse,
            child: _styledRow(context, item.row),
            builder: (context, child) {
              final phase = (_pulse.value * 2) % 1;
              final intensity = 1 - (2 * phase - 1).abs();
              return Stack(children: [
                child!,
                Positioned.fill(child: IgnorePointer(child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.primary.withValues(alpha: intensity * .22),
                    borderRadius: BorderRadius.circular(16),
                  ),
                ))),
              ]);
            },
          ) : _styledRow(context, item.row),
        ),
      );
    }
    flush();
    return Scaffold(
      appBar: AppBar(title: Text(category.title)),
      body: SafeArea(
        top: false,
        child: ReturnTop(
          bottom: 12,
          child: ScrollTopFade(
            child: SingleChildScrollView(
              padding: context.pagePadding(16, 8, 16, 72),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: groups,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _StoredToggle extends StatefulWidget {
  const _StoredToggle({
    required this.setting,
    required this.title,
    required this.icon,
    required this.initial,
  });
  final String setting, title;
  final IconData icon;
  final bool initial;
  @override
  State<_StoredToggle> createState() => _StoredToggleState();
}

class _StoredToggleState extends State<_StoredToggle> {
  @override
  Widget build(BuildContext context) => _styledRow(
    context,
    SettingRow(
      icon: widget.icon,
      title: widget.title,
      trailing: Segmented(
        options: [context.l10n.off, context.l10n.on],
        index: LocalStore.setting(widget.setting, widget.initial) ? 1 : 0,
        onChanged: (i) async {
          await LocalStore.writeSetting(widget.setting, i == 1);
          if (mounted) setState(() {});
        },
      ),
    ),
  );
}

class _DeletionDuration extends StatefulWidget {
  const _DeletionDuration();
  @override
  State<_DeletionDuration> createState() => _DeletionDurationState();
}

class _DeletionDurationState extends State<_DeletionDuration> {
  @override
  Widget build(BuildContext context) {
    const durations = [2, 3, 5, 7, 10];
    final selected = LocalStore.setting('plusDeleteSeconds', 5);
    final options = durations.map((n) => '$n s').toList();
    return _styledRow(
      context,
      NavRow(
        icon: LucideIcons.undo2,
        title: context.l10n.plus_prefs_delete,
        subtitle: context.l10n.plus_prefs_delete_sub,
        value: '$selected s',
        onTap: () => showOptionSheet(
          context,
          title: context.l10n.plus_prefs_delete,
          options: options,
          index: durations.contains(selected) ? durations.indexOf(selected) : 2,
          onSelected: (i) async {
            await LocalStore.writeSetting('plusDeleteSeconds', durations[i]);
            if (mounted) setState(() {});
          },
        ),
      ),
    );
  }
}
