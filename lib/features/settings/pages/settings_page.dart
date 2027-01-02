import 'package:streak/features/settings/pages/preferences_page.dart';
import 'package:streak/core/widgets/streak_filter.dart';
import 'dart:io';
import 'package:streak/features/settings/pages/profile_editor.dart';

import 'package:flutter/material.dart';
import 'package:streak/features/settings/pages/habit_options.dart';
import 'package:streak/core/widgets/top_fade.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:streak/app/theme/app_tokens.dart';
import 'package:streak/core/extensions/inset_extensions.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/core/utils/app_dirs.dart';
import 'package:streak/core/widgets/entrance.dart';
import 'package:streak/core/widgets/section_label.dart';
import 'package:streak/features/settings/data_folder_actions.dart';
import 'package:streak/features/settings/font_actions.dart';
import 'package:streak/features/settings/pages/about_page.dart';
import 'package:streak/features/settings/pages/app_style_page.dart';
import 'package:streak/features/settings/pages/archived_habits_page.dart';
import 'package:streak/features/settings/pages/express_settings_page.dart';
import 'package:streak/features/settings/pages/minimal_settings_page.dart';
import 'package:streak/features/settings/settings_actions.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'package:streak/features/settings/widgets/settings_rows.dart';
import 'package:streak/features/settings/widgets/import_apps_card.dart';
import 'package:streak/features/settings/widgets/minimal_settings_widgets.dart';
import 'package:streak/features/settings/widgets/color_theme_sheet.dart';
import 'package:streak/features/settings/widgets/settings_sheets.dart';
import 'package:streak/features/settings/widgets/support_thanks.dart';
import 'package:streak/features/settings/widgets/widget_style_list.dart';

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    if (settings.isExpressStyle) return const ExpressSettingsPage();
    return settings.isMinimalStyle
        ? const MinimalSettingsPage()
        : const ClassicSettingsPage();
  }
}

class ClassicSettingsPage extends StatelessWidget {
  const ClassicSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();

    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.settings)),
      body: ScrollTopFade(child: ListView(
        padding: context.pagePadding(16, 16, 16, 104),
        children: [
          if (settings.avatar.active)
            ProfileSummary(settings: settings, onEdit: () => SettingsActions.editProfile(context))
          else
          Entrance(
            child: _ProfileHeader(
              name: settings.profileName.isEmpty
                  ? context.l10n.default_user
                  : settings.profileName,
              photoPath: settings.profilePhoto,
            ),
          ),
          const SizedBox(height: 24),
          Entrance(
            index: 1,
            child: Card(
              child: PickerRow(
                icon: LucideIcons.smartphone,
                title: context.l10n.app_style,
                value: switch (settings.appStyle) {
                  1 => context.l10n.style_minimal,
                  2 => context.l10n.style_express,
                  _ => context.l10n.style_classic,
                },
                onTap: () => AppNavigator.push(const AppStylePage()),
              ),
            ),
          ),
          const SizedBox(height: 24),
          Entrance(
            index: 2,
            child: Card(
              child: Column(
                children: [
                  NavRow(
                    icon: LucideIcons.palette,
                    title: context.l10n.appearance,
                    subtitle: context.l10n.appearance_sub,
                    onTap: () =>
                        AppNavigator.push(const _ClassicAppearancePage()),
                  ),
                  settingsDivider(context),
                  NavRow(
                    icon: LucideIcons.slidersHorizontal,
                    title: context.l10n.preferences,
                    subtitle: context.l10n.preferences_sub,
                    onTap: () =>
                        AppNavigator.push(const PreferencesPage()),
                  ),
                  settingsDivider(context),
                  NavRow(
                    icon: LucideIcons.database,
                    title: context.l10n.data,
                    subtitle: context.l10n.data_sub,
                    onTap: () => AppNavigator.push(const _ClassicDataPage()),
                  ),
                  if (settings.showSupport) ...[
                  settingsDivider(context),
                  NavRow(
                    icon: LucideIcons.heartHandshake,
                    title: context.l10n.support,
                    subtitle: context.l10n.support_sub,
                    onTap: () =>
                        AppNavigator.push(const _ClassicSupportPage()),
                  ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          if (settings.showAbout)
          Entrance(
            index: 3,
            child: Card(
              child: NavRow(
                icon: LucideIcons.info,
                title: 'Streak Plus',
                subtitle: context.l10n.about_app_sub,
                onTap: () => AppNavigator.push(const AboutPage()),
              ),
            ),
          ),
          const PlusLinks(),
        ],
      )),
    );
  }
}

class _ClassicSection extends StatelessWidget {
  const _ClassicSection({
    required this.title,
    required this.label,
    required this.children,
    this.lead,
    this.after,
  });

  final String title;
  final String label;
  final List<Widget> children;
  final Widget? lead;
  final Widget? after;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ScrollTopFade(child: ListView(
        padding: context.pagePadding(16, 8, 16, 24),
        children: [
          Entrance(child: SectionLabel(label)),
          if (lead != null) Entrance(index: 1, child: lead!),
          if (lead != null) const SizedBox(height: 12),
          Entrance(index: 1, child: Card(child: Column(children: children))),
          if (after != null) Entrance(index: 2, child: after!),
        ],
      )),
    );
  }
}

class _ClassicAppearancePage extends StatelessWidget {
  const _ClassicAppearancePage();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final icons = [
      context.l10n.icon_default,
      context.l10n.icon_neutral,
      context.l10n.icon_accent,
    ];

    final pt = Localizations.localeOf(context).languageCode == 'pt';
    final groups = <String, List<Widget>>{
      (pt ? 'Tema e cores' : 'Theme and colors'): [
        SettingRow(
          icon: LucideIcons.sunMoon,
          title: context.l10n.theme,
          subtitle: context.l10n.theme_sub,
          trailing: Segmented(
            options: [
              context.l10n.system,
              context.l10n.light,
              context.l10n.dark,
            ],
            index: settings.themeMode.index,
            onChanged: (i) => settings.setThemeMode(ThemeMode.values[i]),
          ),
        ),
        PickerRow(
          icon: LucideIcons.swatchBook,
          title: context.l10n.color_theme,
          subtitle: context.l10n.color_theme_sub,
          value: colorThemeLabel(context, settings.colorTheme),
          onTap: () => showColorThemeSheet(context),
        ),
        if (settings.colorTheme == null)
        PickerRow(
          icon: LucideIcons.palette,
          title: context.l10n.accent_color,
          subtitle: context.l10n.accent_color_sub,
          value: null,
          trailing: _AccentDot(color: settings.accentColor),
          onTap: () => showAccentSheet(context),
        ),
      ],
      (pt ? 'Estilo e leitura' : 'Style and text'): [
        PickerRow(icon:Icons.tune, title:filterTitle(context),value:null,onTap:()=>AppNavigator.push(const FilterStylePage())),
        PickerRow(
          icon: LucideIcons.image,
          title: context.l10n.app_background,
          subtitle: context.l10n.app_background_sub,
          value: SettingsActions.backgroundLabel(
            context,
            settings.appBackground,
          ),
          onTap: () => showBackgroundSheet(context),
        ),
        PickerRow(
          icon: LucideIcons.type,
          title: context.l10n.font_file,
          subtitle: context.l10n.font_sub,
          value: fontLabel(context, settings),
          onTap: () => pickAppFont(context),
        ),
        SettingRow(
          icon: LucideIcons.squareCheck,
          title: context.l10n.check_style,
          subtitle: context.l10n.check_style_sub,
          trailing: Segmented(
            options: [
              context.l10n.square,
              context.l10n.circle,
              context.l10n.check_flame,
            ],
            index: settings.checkStyle,
            onChanged: settings.setCheckStyle,
          ),
        ),
        if (hasAppIcons) ...[
            PickerRow(
            icon: LucideIcons.appWindow,
            title: context.l10n.app_icon,
            subtitle: context.l10n.app_icon_sub,
            value: icons[settings.appIcon],
            onTap: () => showOptionSheet(
              context,
              title: context.l10n.app_icon,
              options: icons,
              index: settings.appIcon,
              onSelected: settings.setAppIcon,
            ),
          ),
        ],
      ],
      (pt ? 'Recursos' : 'Features'): [
        NavRow(
          icon: LucideIcons.gauge,
          title: context.l10n.performance,
          subtitle: context.l10n.performance_sub,
          onTap: () => AppNavigator.push(const _ClassicPerformancePage()),
        ),
        if (Platform.isAndroid) ...[
            NavRow(
            icon: LucideIcons.layoutDashboard,
            title: context.l10n.widgets,
            subtitle: context.l10n.widgets_sub,
            onTap: () => AppNavigator.push(const _ClassicWidgetsPage()),
          ),
        ],
      ],
      context.l10n.plus_visibility: [const ShortcutVisibility()],
    };
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.appearance)),
      body: ScrollTopFade(child: ListView(
        padding: context.pagePadding(16, 8, 16, 28),
        children: [
          for (final group in groups.entries) ...[
            SectionLabel(group.key),
            Card(child: Column(children: [
              for (final (i, row) in group.value.indexed) ...[
                if (i > 0) settingsDivider(context),
                row,
              ],
            ])),
            const SizedBox(height: 20),
          ],
        ],
      )),
    );
  }
}

class _ClassicPerformancePage extends StatelessWidget {
  const _ClassicPerformancePage();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();

    return _ClassicSection(
      title: context.l10n.performance,
      label: context.l10n.performance_sub,
      children: [
        SettingRow(
          icon: LucideIcons.blend,
          title: context.l10n.glass_effects,
          subtitle: context.l10n.glass_effects_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.glassEffects ? 1 : 0,
            onChanged: (i) => settings.setGlassEffects(i == 1),
          ),
        ),
        settingsDivider(context),
        SettingRow(
          icon: LucideIcons.sparkles,
          title: context.l10n.animations,
          subtitle: context.l10n.animations_sub,
          trailing: Segmented(
            options: [context.l10n.off, context.l10n.on],
            index: settings.animations ? 1 : 0,
            onChanged: (i) => settings.setAnimations(i == 1),
          ),
        ),
      ],
    );
  }
}

class _ClassicWidgetsPage extends StatelessWidget {
  const _ClassicWidgetsPage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.l10n.widgets)),
      body: ScrollTopFade(child: ListView(
        padding: context.pagePadding(16, 8, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
            child: Text(
              context.l10n.widgets_hint,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                color: context.tokens.muted,
              ),
            ),
          ),
          const WidgetStyleList(),
        ],
      )),
    );
  }
}

class _ClassicDataPage extends StatelessWidget {
  const _ClassicDataPage();

  @override
  Widget build(BuildContext context) {
    return _ClassicSection(
      title: context.l10n.data,
      label: context.l10n.data_sub,
      lead: ImportAppsCard(
        onTap: () => SettingsActions.importFromApp(context),
      ),
      children: [
        NavRow(
          icon: LucideIcons.upload,
          title: context.l10n.import_backup,
          subtitle: context.l10n.import_backup_sub,
          onTap: () => SettingsActions.importBackup(context),
        ),
        settingsDivider(context),
        NavRow(
          icon: LucideIcons.download,
          title: context.l10n.export_backup,
          subtitle: context.l10n.export_backup_sub,
          onTap: () => SettingsActions.exportBackup(context),
        ),
        settingsDivider(context),
        NavRow(
          icon: LucideIcons.databaseBackup,
          title: context.l10n.auto_backup,
          subtitle: SettingsActions.autoBackupSubtitle(context),
          onTap: () => SettingsActions.pickAutoBackup(context),
        ),
        if (SettingsActions.canRefresh(context)) ...[
          settingsDivider(context),
          NavRow(
            icon: LucideIcons.refreshCw,
            title: context.l10n.refresh_now,
            subtitle: context.l10n.refresh_now_sub,
            onTap: () => SettingsActions.refreshFolder(context),
          ),
        ],
        if (DataFolderActions.available) ...[
          settingsDivider(context),
          NavRow(
            icon: LucideIcons.folderInput,
            title: context.l10n.data_folder,
            subtitle: dataPath,
            onTap: () => DataFolderActions.pick(context),
          ),
        ],
        settingsDivider(context),

        NavRow(
          icon: LucideIcons.archive,
          title: context.l10n.archived_habits,
          subtitle: context.l10n.archived_habits_sub,
          onTap: () => AppNavigator.push(const ArchivedHabitsPage()),
        ),
        NavRow(
          icon: Icons.visibility_off_outlined,
          title: Localizations.localeOf(context).languageCode=='pt'?'Hábitos escondidos':'Hidden habits',
          subtitle: Localizations.localeOf(context).languageCode=='pt'?'Gerenciar visibilidade':'Manage visibility',
          onTap: () => AppNavigator.push(const HiddenHabitsPage()),
        ),
        settingsDivider(context),
        NavRow(
          icon: LucideIcons.eraser,
          title: context.l10n.clear_progress,
          subtitle: context.l10n.clear_progress_sub,
          onTap: () => SettingsActions.clearProgress(context),
        ),
        settingsDivider(context),
        NavRow(
          icon: LucideIcons.triangleAlert,
          tint: context.tokens.danger,
          title: context.l10n.wipe_data,
          subtitle: context.l10n.wipe_data_sub,
          onTap: () => SettingsActions.wipeEverything(context),
        ),
      ],
    );
  }
}

class _ClassicSupportPage extends StatelessWidget {
  const _ClassicSupportPage();

  @override
  Widget build(BuildContext context) {
    return _ClassicSection(
      title: context.l10n.support,
      label: context.l10n.support_sub,
      after: const SupportThanks(),
      children: [
        NavRow(
          icon: LucideIcons.userPlus,
          title: context.l10n.share_friends,
          subtitle: context.l10n.share_friends_sub,
          onTap: () => SettingsActions.shareWithFriend(context),
        ),
        settingsDivider(context),
        LinkRow(
          icon: LucideIcons.star,
          title: context.l10n.github_star_row,
          subtitle: 'Kerlinson/Streak-Plus',
          onTap: () => SettingsActions.openUrl(context, '$kGitHubUrl/tree/dev'),
        ),
        settingsDivider(context),
        LinkRow(
          icon: LucideIcons.info,
          title: 'Streak',
          subtitle: '@InlitX',
          onTap: () => SettingsActions.openUrl(context, kOriginalUrl),
        ),
        settingsDivider(context),
        LinkRow(
          icon: LucideIcons.messageSquare,
          title: context.l10n.report_issue,
          subtitle: context.l10n.report_issue_sub,
          onTap: () => SettingsActions.openUrl(context, '$kIssuesUrl/new'),
        ),
      ],
    );
  }
}

class _AccentDot extends StatelessWidget {
  const _AccentDot({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 24,
      height: 24,
      decoration: BoxDecoration(
        color: color,
        shape: BoxShape.circle,
        border: Border.all(color: context.colors.surface, width: 2),
        boxShadow: [
          BoxShadow(color: color.withValues(alpha: 0.45), blurRadius: 8),
        ],
      ),
    );
  }
}

class _ProfileHeader extends StatelessWidget {
  const _ProfileHeader({required this.name, required this.photoPath});

  final String name;
  final String photoPath;

  @override
  Widget build(BuildContext context) {
    final scheme = context.colors;
    final filePath = photoPath.split('?').first;
    final hasPhoto = filePath.isNotEmpty && File(filePath).existsSync();

    return Column(
      children: [
        Semantics(
          button: true,
          label: context.l10n.change_photo,
          child: GestureDetector(
            onTap: () => SettingsActions.pickProfilePhoto(context),
            child: Container(
              width: 88,
              height: 88,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: scheme.surfaceContainerHighest,
                image: DecorationImage(
                  image: hasPhoto
                      ? FileImage(File(filePath)) as ImageProvider
                      : const AssetImage('assets/profile_default.jpg'),
                  fit: BoxFit.cover,
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: scheme.onSurface,
          ),
        ),
        const SizedBox(height: 8),
        Semantics(
          button: true,
          child: Material(
            color: scheme.primary.withValues(alpha: 0.12),
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: () => SettingsActions.editProfile(context),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                child: Text(
                  context.l10n.edit_profile,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: scheme.primary,
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
