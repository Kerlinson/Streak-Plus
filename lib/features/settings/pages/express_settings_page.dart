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
import 'package:streak/core/express/express_motion.dart';
import 'package:streak/core/widgets/setting_info.dart';
import 'package:streak/core/express/express_page.dart';
import 'package:streak/core/express/express_shapes.dart';
import 'package:streak/core/express/express_surface.dart';
import 'package:streak/core/express/express_switch.dart';
import 'package:streak/core/express/express_type.dart';
import 'package:streak/core/extensions/inset_extensions.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/core/utils/app_dirs.dart';
import 'package:streak/core/utils/responsive.dart';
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

class ExpressSettingsPage extends StatelessWidget {
  const ExpressSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final listed = stackedRows(context);

    final items = <Widget>[
      ExpressHeadline(title: context.l10n.settings),
      const SizedBox(height: 20),
          if (settings.avatar.active)
            ProfileSummary(settings: settings, onEdit: () => SettingsActions.editProfile(context))
          else
      const _ProfileHero(),
      const SizedBox(height: 10),
      ExpressGroup(
        children: [
          ExpressTile(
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
      const SizedBox(height: 22),
      if (listed)
        ExpressGroup(
          children: [
            ExpressTile(
              icon: LucideIcons.palette,
              title: context.l10n.appearance,
              subtitle: context.l10n.appearance_sub,
              onTap: () => AppNavigator.push(const _AppearancePage()),
            ),
            ExpressTile(
              icon: LucideIcons.slidersHorizontal,
              title: context.l10n.preferences,
              subtitle: context.l10n.preferences_sub,
              onTap: () => AppNavigator.push(const PreferencesPage()),
            ),
            ExpressTile(
              icon: LucideIcons.database,
              title: context.l10n.data,
              subtitle: context.l10n.data_sub,
              onTap: () => AppNavigator.push(const _DataPage()),
            ),
            if (settings.showSupport)
            ExpressTile(
              icon: LucideIcons.heartHandshake,
              title: context.l10n.support,
              subtitle: context.l10n.support_sub,
              onTap: () => AppNavigator.push(const _SupportPage()),
            ),
          ],
        ),
      if (!listed) IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _SectionTile(
                icon: LucideIcons.palette,
                title: context.l10n.appearance,
                subtitle: context.l10n.appearance_sub,
                onTap: () => AppNavigator.push(const _AppearancePage()),
              ),
            ),
            const SizedBox(width: Express.groupGap),
            Expanded(
              child: _SectionTile(
                icon: LucideIcons.slidersHorizontal,
                title: context.l10n.preferences,
                subtitle: context.l10n.preferences_sub,
                onTap: () => AppNavigator.push(const PreferencesPage()),
              ),
            ),
          ],
        ),
      ),
      if (!listed) const SizedBox(height: Express.groupGap),
      if (!listed) IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: _SectionTile(
                icon: LucideIcons.database,
                title: context.l10n.data,
                subtitle: context.l10n.data_sub,
                onTap: () => AppNavigator.push(const _DataPage()),
              ),
            ),
            if (settings.showSupport)
            const SizedBox(width: Express.groupGap),
            if (settings.showSupport)
            Expanded(
              child: _SectionTile(
                icon: LucideIcons.heartHandshake,
                title: context.l10n.support,
                subtitle: context.l10n.support_sub,
                onTap: () => AppNavigator.push(const _SupportPage()),
              ),
            ),
          ],
        ),
      ),
      const SizedBox(height: 22),
      if (settings.showAbout)
      ExpressGroup(
        children: [
          ExpressTile(
            icon: LucideIcons.info,
            title: 'Streak Plus',
            subtitle: context.l10n.about_app_sub,
            onTap: () => AppNavigator.push(const AboutPage()),
          ),
        ],
      ),
      const PlusLinks(),
      const SizedBox(height: 24),
      const _Footer(),
    ];

    return BriefRows(child: Scaffold(
      appBar: AppBar(toolbarHeight: 52),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: ListView(
            padding: context.pagePadding(18, 0, 18, 128),
            children: [
              for (var i = 0; i < items.length; i++)
                ExpressReveal(index: i, child: items[i]),
            ],
          ),
        ),
      ),
    ));
  }
}

class _SectionTile extends StatelessWidget {
  const _SectionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final accent = context.colors.primary;

    return ExpressSquish(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.fromLTRB(18, 20, 16, 20),
        decoration: BoxDecoration(
          color: expressSurface(context),
          borderRadius: BorderRadius.circular(Express.heroRadius),
          border: expressHairline(context),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ExpressBlob(
              size: 46,
              color: accent.withValues(alpha: 0.16),
              shape: ExpressShape.cookie,
              child: Icon(icon, size: 21, color: accent),
            ),
            const SizedBox(height: 18),
            const Spacer(),
            Text(
              title,
              style: ExpressType.headline.at(
                17,
                height: 1.1,
                weight: 800,
                color: context.colors.onSurface,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              subtitle,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: ExpressType.body.at(
                12,
                height: 1.35,
                color: context.tokens.muted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AppearancePage extends StatelessWidget {
  const _AppearancePage();

  @override
  Widget build(BuildContext context) => BriefRows(child: ExpressScaffold(
    title: context.l10n.appearance,
    subtitle: context.l10n.appearance_sub,
    children: _appearanceTiles(context),
  ));
}

class _DataPage extends StatelessWidget {
  const _DataPage();

  @override
  Widget build(BuildContext context) => BriefRows(child: ExpressScaffold(
    title: context.l10n.data,
    subtitle: context.l10n.data_sub,
    children: _dataTiles(context),
  ));
}

class _SupportPage extends StatelessWidget {
  const _SupportPage();

  @override
  Widget build(BuildContext context) => BriefRows(child: ExpressScaffold(
    title: context.l10n.support,
    subtitle: context.l10n.support_sub,
    children: _supportTiles(context),
  ));
}

class _ProfileHero extends StatelessWidget {
  const _ProfileHero();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final name = settings.profileName.isEmpty
        ? context.l10n.default_user
        : settings.profileName;
    final filePath = settings.profilePhoto.split('?').first;
    final hasPhoto = filePath.isNotEmpty && File(filePath).existsSync();

    return ExpressCard(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Semantics(
            button: true,
            label: context.l10n.change_photo,
            child: GestureDetector(
              onTap: () => SettingsActions.pickProfilePhoto(context),
              child: SizedBox(
                width: 72,
                height: 72,
                child: DecoratedBox(
                  decoration: ShapeDecoration(
                    shape: const ExpressBorder(shape: ExpressShape.cookie),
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
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: ExpressType.display.at(
                    26,
                    height: 1.1,
                    spacing: -0.4,
                    color: context.colors.onSurface,
                  ),
                ),
                const SizedBox(height: 8),
                Semantics(
                  button: true,
                  child: Material(
                    color: context.colors.primary.withValues(alpha: 0.12),
                    shape: const StadiumBorder(),
                    child: InkWell(
                      customBorder: const StadiumBorder(),
                      onTap: () => SettingsActions.editProfile(context),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 7,
                        ),
                        child: Text(
                          context.l10n.edit_profile,
                          style: ExpressType.body.at(
                            13,
                            weight: 700,
                            color: context.colors.primary,
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({
    required this.icon,
    required this.title,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.enabled = true,
  });

  final IconData icon;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final tile = ExpressTile(
      icon: icon,
      title: title,
      subtitle: subtitle,
      onTap: () => onChanged(!value),
      trailing: ExpressSwitch(value: value, onChanged: onChanged),
    );
    if (enabled && subtitle != null) {
      return SettingInfo(
        icon: icon,
        title: title,
        text: subtitle!,
        control: ExpressSwitch(value: value, onChanged: onChanged),
        builder: (context, open) => ExpressTile(
          icon: icon,
          title: title,
          onTap: open,
          trailing: ExpressSwitch(value: value, onChanged: onChanged),
        ),
      );
    }
    if (enabled) return tile;
    return IgnorePointer(child: Opacity(opacity: 0.45, child: tile));
  }
}

List<Widget> _appearanceTiles(BuildContext context) {
  final settings = context.watch<SettingsController>();
  final themes = [
    context.l10n.system,
    context.l10n.light,
    context.l10n.dark,
  ];
  final checks = [
    context.l10n.square,
    context.l10n.circle,
    context.l10n.check_flame,
  ];
  final icons = [
    context.l10n.icon_default,
    context.l10n.icon_neutral,
    context.l10n.icon_accent,
  ];

  return [
    ExpressGroup(
      children: [
        const ShortcutVisibility(),
        ExpressTile(
          icon: LucideIcons.sunMoon,
          title: context.l10n.theme,
          subtitle: context.l10n.theme_sub,
          value: themes[settings.themeMode.index],
          onTap: () => showOptionSheet(
            context,
            title: context.l10n.theme,
            options: themes,
            index: settings.themeMode.index,
            onSelected: (i) => settings.setThemeMode(ThemeMode.values[i]),
          ),
        ),
        ExpressTile(
          icon: LucideIcons.swatchBook,
          title: context.l10n.color_theme,
          subtitle: context.l10n.color_theme_sub,
          value: colorThemeLabel(context, settings.colorTheme),
          onTap: () => showColorThemeSheet(context),
        ),
        if (settings.colorTheme == null)
        ExpressTile(
          icon: LucideIcons.palette,
          title: context.l10n.accent_color,
          subtitle: context.l10n.accent_color_sub,
          trailing: ExpressBlob(
            size: 26,
            color: settings.accentColor,
            shape: ExpressShape.cookie,
          ),
          onTap: () => showAccentSheet(context),
        ),
        ExpressTile(icon:Icons.tune, title:filterTitle(context),value:null,onTap:()=>AppNavigator.push(const FilterStylePage())),
        ExpressTile(
          icon: LucideIcons.image,
          title: context.l10n.app_background,
          subtitle: context.l10n.app_background_sub,
          value: SettingsActions.backgroundLabel(
            context,
            settings.appBackground,
          ),
          onTap: () => showBackgroundSheet(context),
        ),
        ExpressTile(
          icon: LucideIcons.type,
          title: context.l10n.font_file,
          subtitle: context.l10n.font_sub,
          value: fontLabel(context, settings),
          onTap: () => pickAppFont(context),
        ),
        ExpressTile(
          icon: LucideIcons.squareCheck,
          title: context.l10n.check_style,
          subtitle: context.l10n.check_style_sub,
          value: checks[settings.checkStyle],
          onTap: () => showOptionSheet(
            context,
            title: context.l10n.check_style,
            options: checks,
            index: settings.checkStyle,
            onSelected: settings.setCheckStyle,
          ),
        ),
        if (hasAppIcons)
          ExpressTile(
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
        ExpressTile(
          icon: LucideIcons.gauge,
          title: context.l10n.performance,
          subtitle: context.l10n.performance_sub,
          onTap: () => AppNavigator.push(const _PerformancePage()),
        ),
        if (Platform.isAndroid)
          ExpressTile(
            icon: LucideIcons.layoutDashboard,
            title: context.l10n.widgets,
            subtitle: context.l10n.widgets_sub,
            onTap: () => AppNavigator.push(const _WidgetsPage()),
          ),
      ],
    ),
  ];
}

class _PerformancePage extends StatelessWidget {
  const _PerformancePage();

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();

    return BriefRows(child: ExpressScaffold(
      title: context.l10n.performance,
      subtitle: context.l10n.performance_sub,
      children: [
        ExpressGroup(
          children: [
            _Toggle(
              icon: LucideIcons.sparkles,
              title: context.l10n.animations,
              subtitle: context.l10n.animations_sub,
              value: settings.animations,
              onChanged: settings.setAnimations,
            ),
          ],
        ),
      ],
    ));
  }
}

class _WidgetsPage extends StatelessWidget {
  const _WidgetsPage();

  @override
  Widget build(BuildContext context) => BriefRows(child: ExpressScaffold(
    title: context.l10n.widgets,
    subtitle: context.l10n.widgets_hint,
    children: const [WidgetStyleList()],
  ));
}

List<Widget> _dataTiles(BuildContext context) {
  return [
    ImportAppsCard(onTap: () => SettingsActions.importFromApp(context)),
    const SizedBox(height: 12),
    ExpressGroup(
      children: [
        ExpressTile(
          icon: LucideIcons.upload,
          title: context.l10n.import_backup,
          subtitle: context.l10n.import_backup_sub,
          onTap: () => SettingsActions.importBackup(context),
        ),
        ExpressTile(
          icon: LucideIcons.download,
          title: context.l10n.export_backup,
          subtitle: context.l10n.export_backup_sub,
          onTap: () => SettingsActions.exportBackup(context),
        ),
        ExpressTile(
          icon: LucideIcons.databaseBackup,
          title: context.l10n.auto_backup,
          subtitle: SettingsActions.autoBackupSubtitle(context),
          onTap: () => SettingsActions.pickAutoBackup(context),
        ),
        if (SettingsActions.canRefresh(context))
          ExpressTile(
            icon: LucideIcons.refreshCw,
            title: context.l10n.refresh_now,
            subtitle: context.l10n.refresh_now_sub,
            onTap: () => SettingsActions.refreshFolder(context),
          ),
        if (DataFolderActions.available)
          ExpressTile(
            icon: LucideIcons.folderInput,
            title: context.l10n.data_folder,
            subtitle: dataPath,
            onTap: () => DataFolderActions.pick(context),
          ),
        ExpressTile(
          icon: LucideIcons.trash2,
          title: Localizations.localeOf(context).languageCode=='pt'?'Lixeira':'Trash',
          onTap: () => AppNavigator.push(const TodoRecyclePage()),
        ),
        ExpressTile(
          icon: LucideIcons.archive,
          title: context.l10n.archived_habits,
          subtitle: context.l10n.archived_habits_sub,
          onTap: () => AppNavigator.push(const ArchivedHabitsPage()),
        ),
        ExpressTile(
          icon: Icons.visibility_off_outlined,
          title: Localizations.localeOf(context).languageCode=='pt'?'Hábitos escondidos':'Hidden habits',
          subtitle: Localizations.localeOf(context).languageCode=='pt'?'Gerenciar visibilidade':'Manage visibility',
          onTap: () => AppNavigator.push(const HiddenHabitsPage()),
        ),
        ExpressTile(
          icon: LucideIcons.eraser,
          title: context.l10n.clear_progress,
          subtitle: context.l10n.clear_progress_sub,
          onTap: () => SettingsActions.clearProgress(context),
        ),
        ExpressTile(
          icon: LucideIcons.triangleAlert,
          title: context.l10n.wipe_data,
          subtitle: context.l10n.wipe_data_sub,
          tint: context.tokens.danger,
          onTap: () => SettingsActions.wipeEverything(context),
        ),
      ],
    ),
  ];
}

List<Widget> _supportTiles(BuildContext context) {
  return [
    ExpressGroup(
      children: [
        ExpressTile(
          icon: LucideIcons.userPlus,
          title: context.l10n.share_friends,
          subtitle: context.l10n.share_friends_sub,
          onTap: () => SettingsActions.shareWithFriend(context),
        ),
        ExpressTile(
          icon: LucideIcons.star,
          title: context.l10n.github_star_row,
          subtitle: 'Kerlinson/Streak-Plus',
          onTap: () => SettingsActions.openUrl(context, '$kGitHubUrl/tree/dev'),
        ),
        ExpressTile(
          icon: LucideIcons.info,
          title: 'Streak',
          subtitle: '@InlitX',
          onTap: () => SettingsActions.openUrl(context, kOriginalUrl),
        ),
        ExpressTile(
          icon: LucideIcons.messageSquare,
          title: context.l10n.report_issue,
          subtitle: context.l10n.report_issue_sub,
          onTap: () => SettingsActions.openUrl(context, '$kIssuesUrl/new'),
        ),
      ],
    ),
    const SupportThanks(),
  ];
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
        AnimatedContainer(
          duration: Express.slow,
          curve: Express.bouncy,
          width: 54,
          height: 54,
          decoration: ShapeDecoration(
            color: context.colors.primary.withValues(alpha: 0.14),
            shape: const ExpressBorder(shape: ExpressShape.flower),
          ),
          child: Icon(
            LucideIcons.flame,
            size: 22,
            color: context.colors.primary,
          ),
        ),
        const SizedBox(height: 14),
        Text(
          'STREAK PLUS $_version'.trim(),
          style: ExpressType.body.at(
            12,
            weight: 800,
            spacing: 2.4,
            color: muted.withValues(alpha: 0.7),
          ),
        ),
      ],
    );
  }
}
