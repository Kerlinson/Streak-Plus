import 'package:streak/features/settings/pages/preferences_page.dart';
import 'package:streak/core/widgets/streak_filter.dart';
import 'dart:io';
import 'package:streak/features/settings/pages/profile_editor.dart';

import 'package:flutter/material.dart';
import 'package:streak/features/settings/pages/habit_options.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:streak/app/theme/app_tokens.dart';
import 'package:streak/core/extensions/inset_extensions.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/core/utils/app_dirs.dart';
import 'package:streak/features/settings/data_folder_actions.dart';
import 'package:streak/features/settings/font_actions.dart';
import 'package:streak/features/settings/pages/about_page.dart';
import 'package:streak/features/settings/pages/app_style_page.dart';
import 'package:streak/features/settings/pages/archived_habits_page.dart';
import 'package:streak/features/settings/pages/todo_recycle_page.dart';
import 'package:streak/features/settings/settings_actions.dart';
import 'package:streak/features/settings/widgets/support_thanks.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'package:streak/features/settings/widgets/import_apps_card.dart';
import 'package:streak/features/settings/widgets/minimal_settings_widgets.dart';
import 'package:streak/features/settings/widgets/color_theme_sheet.dart';
import 'package:streak/features/settings/widgets/settings_sheets.dart';
import 'package:streak/features/settings/widgets/widget_style_list.dart';

class MinimalSettingsPage extends StatelessWidget {
  const MinimalSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();

    return Scaffold(
      appBar: AppBar(toolbarHeight: 52),
      body: ListView(
        padding: context.pagePadding(22, 0, 22, 40),
        children: [
          if (settings.avatar.active)
            ProfileSummary(settings: settings, onEdit: () => SettingsActions.editProfile(context))
          else
          _ProfileRow(
            name: settings.profileName.isEmpty
                ? context.l10n.default_user
                : settings.profileName,
            photoPath: settings.profilePhoto,
          ),
          const SizedBox(height: 28),
          SoftCard(
            children: [
              SoftRow(
                icon: LucideIcons.smartphone,
                title: context.l10n.app_style,
                value: switch (settings.appStyle) {
                  1 => context.l10n.style_minimal,
                  2 => context.l10n.style_express,
                  _ => context.l10n.style_classic,
                },
                onTap: () => AppNavigator.push(const AppStylePage()),
              ),
            ],
          ),
          const SizedBox(height: 14),
          SoftCard(
            children: [
              SoftRow(
                icon: LucideIcons.palette,
                title: context.l10n.appearance,
                subtitle: context.l10n.appearance_sub,
                onTap: () => AppNavigator.push(const _AppearancePage()),
              ),
              SoftRow(
                icon: LucideIcons.slidersHorizontal,
                title: context.l10n.preferences,
                subtitle: context.l10n.preferences_sub,
                onTap: () => AppNavigator.push(const PreferencesPage()),
              ),
              SoftRow(
                icon: LucideIcons.database,
                title: context.l10n.data,
                subtitle: context.l10n.data_sub,
                onTap: () => AppNavigator.push(const _DataPage()),
              ),
              if (settings.showSupport)
              SoftRow(
                icon: LucideIcons.heartHandshake,
                title: context.l10n.support,
                subtitle: context.l10n.support_sub,
                onTap: () => AppNavigator.push(const _SupportPage()),
              ),
            ],
          ),
          const SizedBox(height: 14),
          if (settings.showAbout)
          SoftCard(
            children: [
              SoftRow(
                icon: LucideIcons.info,
                title: 'Streak Plus',
                subtitle: context.l10n.about_app_sub,
                onTap: () => AppNavigator.push(const AboutPage()),
              ),
            ],
          ),
          const PlusLinks(),
          const SizedBox(height: 32),
          const _Footer(),
        ],
      ),
    );
  }
}

class _Footer extends StatefulWidget {
  const _Footer();

  @override
  State<_Footer> createState() => _FooterState();
}

class _FooterState extends State<_Footer> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    PackageInfo.fromPlatform().then((info) {
      if (mounted) setState(() => _version = 'v${info.version}');
    });
  }

  @override
  Widget build(BuildContext context) {
    final muted = context.tokens.muted;
    return Column(
      children: [
        Text(
          'STREAK PLUS',
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: 3.2,
            color: muted.withValues(alpha: 0.7),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          context.l10n.plus_based,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12.5,
            height: 1.5,
            fontWeight: FontWeight.w400,
            color: muted.withValues(alpha: 0.6),
          ),
        ),
        const SizedBox(height: 10),
        Text(
          _version,
          style: TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            letterSpacing: 1,
            color: muted.withValues(alpha: 0.45),
          ),
        ),
      ],
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({required this.name, required this.photoPath});

  final String name;
  final String photoPath;

  @override
  Widget build(BuildContext context) {
    final filePath = photoPath.split('?').first;
    final hasPhoto = filePath.isNotEmpty && File(filePath).existsSync();

    return Row(
      children: [
        Semantics(
          button: true,
          label: context.l10n.change_photo,
          child: GestureDetector(
            onTap: () => SettingsActions.pickProfilePhoto(context),
            child: Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: context.colors.surfaceContainerHighest,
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
        const SizedBox(width: 16),
        Expanded(
          child: Semantics(
            button: true,
            label: context.l10n.edit_profile,
            child: GestureDetector(
              onTap: () => SettingsActions.editProfile(context),
              behavior: HitTestBehavior.opaque,
              child: Row(
                children: [
                  Flexible(
                    child: Text(
                      name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w700,
                        height: 1.2,
                        color: context.colors.onSurface,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Icon(
                    LucideIcons.pencil,
                    size: 13,
                    color: context.tokens.muted.withValues(alpha: 0.7),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _AppearancePage extends StatelessWidget {
  const _AppearancePage();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();

    return MinimalPage(
      title: context.l10n.appearance,
      subtitle: context.l10n.appearance_sub,
      children: [
        SoftCard(
          children: [
        const ShortcutVisibility(),
            SoftRow(
              icon: LucideIcons.sunMoon,
              title: context.l10n.theme,
              subtitle: context.l10n.theme_sub,
              value: [
                context.l10n.system,
                context.l10n.light,
                context.l10n.dark,
              ][settings.themeMode.index],
              onTap: () => showOptionSheet(
                context,
                title: context.l10n.theme,
                options: [
                  context.l10n.system,
                  context.l10n.light,
                  context.l10n.dark,
                ],
                index: settings.themeMode.index,
                onSelected: (i) => settings.setThemeMode(ThemeMode.values[i]),
              ),
            ),
            SoftRow(
              icon: LucideIcons.swatchBook,
              title: context.l10n.color_theme,
              subtitle: context.l10n.color_theme_sub,
              value: colorThemeLabel(context, settings.colorTheme),
              onTap: () => showColorThemeSheet(context),
            ),
            if (settings.colorTheme == null)
            SoftRow(
              icon: LucideIcons.palette,
              title: context.l10n.accent_color,
              subtitle: context.l10n.accent_color_sub,
              trailing: Container(
                width: 20,
                height: 20,
                decoration: BoxDecoration(
                  color: settings.accentColor,
                  shape: BoxShape.circle,
                ),
              ),
              onTap: () => showAccentSheet(context),
            ),
            SoftRow(icon:Icons.tune, title:filterTitle(context),value:null,onTap:()=>AppNavigator.push(const FilterStylePage())),
        SoftRow(
              icon: LucideIcons.image,
              title: context.l10n.app_background,
              subtitle: context.l10n.app_background_sub,
              value: SettingsActions.backgroundLabel(
                context,
                settings.appBackground,
              ),
              onTap: () => showBackgroundSheet(context),
            ),
            SoftRow(
              icon: LucideIcons.type,
              title: context.l10n.font_file,
              subtitle: context.l10n.font_sub,
              value: fontLabel(context, settings),
              onTap: () => pickAppFont(context),
            ),
            SoftRow(
              icon: LucideIcons.squareCheck,
              title: context.l10n.check_style,
              subtitle: context.l10n.check_style_sub,
              value: [
                context.l10n.square,
                context.l10n.circle,
                context.l10n.check_flame,
              ][settings.checkStyle],
              onTap: () => showOptionSheet(
                context,
                title: context.l10n.check_style,
                options: [
                  context.l10n.square,
                  context.l10n.circle,
                  context.l10n.check_flame,
                ],
                index: settings.checkStyle,
                onSelected: settings.setCheckStyle,
              ),
            ),
            if (hasAppIcons) ...[
              SoftRow(
                icon: LucideIcons.appWindow,
                title: context.l10n.app_icon,
                subtitle: context.l10n.app_icon_sub,
                value: [
                  context.l10n.icon_default,
                  context.l10n.icon_neutral,
                  context.l10n.icon_accent,
                ][settings.appIcon],
                onTap: () => showOptionSheet(
                  context,
                  title: context.l10n.app_icon,
                  options: [
                    context.l10n.icon_default,
                    context.l10n.icon_neutral,
                    context.l10n.icon_accent,
                  ],
                  index: settings.appIcon,
                  onSelected: settings.setAppIcon,
                ),
              ),
            ],
            SoftRow(
              icon: LucideIcons.gauge,
              title: context.l10n.performance,
              subtitle: context.l10n.performance_sub,
              onTap: () => AppNavigator.push(const _PerformancePage()),
            ),
            if (Platform.isAndroid)
              SoftRow(
                icon: LucideIcons.layoutDashboard,
                title: context.l10n.widgets,
                subtitle: context.l10n.widgets_sub,
                onTap: () => AppNavigator.push(const _WidgetsPage()),
              ),
          ],
        ),
      ],
    );
  }
}

class _PerformancePage extends StatelessWidget {
  const _PerformancePage();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();

    return MinimalPage(
      title: context.l10n.performance,
      subtitle: context.l10n.performance_sub,
      children: [
        SoftCard(
          children: [
            SoftRow(
              icon: LucideIcons.sparkles,
              title: context.l10n.animations,
              subtitle: context.l10n.animations_sub,
              trailing: _SoftSwitch(
                value: settings.animations,
                onChanged: settings.setAnimations,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _WidgetsPage extends StatelessWidget {
  const _WidgetsPage();

  @override
  Widget build(BuildContext context) => MinimalPage(
    title: context.l10n.widgets,
    subtitle: context.l10n.widgets_hint,
    children: const [WidgetStyleList()],
  );
}

class _SoftSwitch extends StatelessWidget {
  const _SoftSwitch({required this.value, required this.onChanged});

  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: 0.82,
      child: Switch(
        value: value,
        onChanged: onChanged,
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
    );
  }
}

class _DataPage extends StatelessWidget {
  const _DataPage();

  @override
  Widget build(BuildContext context) {
    return MinimalPage(
      title: context.l10n.data,
      subtitle: context.l10n.data_sub,
      children: [
        ImportAppsCard(onTap: () => SettingsActions.importFromApp(context)),
        const SizedBox(height: 12),
        SoftCard(
          children: [
            SoftRow(
              icon: LucideIcons.upload,
              title: context.l10n.import_backup,
              subtitle: context.l10n.import_backup_sub,
              onTap: () => SettingsActions.importBackup(context),
            ),
            SoftRow(
              icon: LucideIcons.download,
              title: context.l10n.export_backup,
              subtitle: context.l10n.export_backup_sub,
              onTap: () => SettingsActions.exportBackup(context),
            ),
            SoftRow(
              icon: LucideIcons.databaseBackup,
              title: context.l10n.auto_backup,
              subtitle: SettingsActions.autoBackupSubtitle(context),
              onTap: () => SettingsActions.pickAutoBackup(context),
            ),
            if (SettingsActions.canRefresh(context))
              SoftRow(
                icon: LucideIcons.refreshCw,
                title: context.l10n.refresh_now,
                subtitle: context.l10n.refresh_now_sub,
                onTap: () => SettingsActions.refreshFolder(context),
              ),
            if (DataFolderActions.available)
              SoftRow(
                icon: LucideIcons.folderInput,
                title: context.l10n.data_folder,
                subtitle: dataPath,
                onTap: () => DataFolderActions.pick(context),
              ),
            SoftRow(
              icon: LucideIcons.trash2,
              title: Localizations.localeOf(context).languageCode=='pt'?'Lixeira':'Trash',
              onTap: () => AppNavigator.push(const TodoRecyclePage()),
            ),
            SoftRow(
              icon: LucideIcons.archive,
              title: context.l10n.archived_habits,
              subtitle: context.l10n.archived_habits_sub,
              onTap: () => AppNavigator.push(const ArchivedHabitsPage()),
            ),
            SoftRow(
              icon: Icons.visibility_off_outlined,
              title: Localizations.localeOf(context).languageCode=='pt'?'Hábitos escondidos':'Hidden habits',
              subtitle: Localizations.localeOf(context).languageCode=='pt'?'Gerenciar visibilidade':'Manage visibility',
              onTap: () => AppNavigator.push(const HiddenHabitsPage()),
            ),
            SoftRow(
              icon: LucideIcons.eraser,
              title: context.l10n.clear_progress,
              subtitle: context.l10n.clear_progress_sub,
              onTap: () => SettingsActions.clearProgress(context),
            ),
            SoftRow(
              icon: LucideIcons.triangleAlert,
              title: context.l10n.wipe_data,
              subtitle: context.l10n.wipe_data_sub,
              onTap: () => SettingsActions.wipeEverything(context),
            ),
          ],
        ),
      ],
    );
  }
}

class _SupportPage extends StatelessWidget {
  const _SupportPage();

  @override
  Widget build(BuildContext context) {
    return MinimalPage(
      title: context.l10n.support,
      subtitle: context.l10n.support_sub,
      children: [
        SoftCard(
          children: [
            SoftRow(
              icon: LucideIcons.userPlus,
              title: context.l10n.share_friends,
              subtitle: context.l10n.share_friends_sub,
              onTap: () => SettingsActions.shareWithFriend(context),
            ),
            SoftRow(
              icon: LucideIcons.star,
              title: context.l10n.github_star_row,
              subtitle: 'Kerlinson/Streak-Plus',
              onTap: () => SettingsActions.openUrl(context, '$kGitHubUrl/tree/dev'),
            ),
            SoftRow(
              icon: LucideIcons.info,
              title: 'Streak',
              subtitle: '@InlitX',
              onTap: () => SettingsActions.openUrl(context, kOriginalUrl),
            ),
            SoftRow(
              icon: LucideIcons.messageSquare,
              title: context.l10n.report_issue,
              subtitle: context.l10n.report_issue_sub,
              onTap: () => SettingsActions.openUrl(context, '$kIssuesUrl/new'),
            ),
          ],
        ),
        const SupportThanks(),
      ],
    );
  }
}
