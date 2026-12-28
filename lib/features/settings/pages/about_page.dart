import 'package:streak/core/utils/image_import.dart';
import 'package:streak/features/settings/pages/presentation_settings_page.dart';
import 'package:flutter/material.dart';
import 'package:streak/core/utils/responsive.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:provider/provider.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/features/settings/settings_actions.dart';
import 'package:streak/features/settings/state/settings_controller.dart';

class ShortcutVisibility extends StatelessWidget {
  const ShortcutVisibility({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    return Column(children: [
      const PresentationSettings(),
      if (supportsOptimization)
        Consumer<SettingsController>(builder: (_, settings, _) => SwitchListTile(
          title: Text(t.plus_webp),
          subtitle: Text(t.plus_webp_hint),
          value: settings.optimizeImages,
          onChanged: settings.setOptimizeImages,
        )),
      if (desktopLayout)
        Consumer<SettingsController>(builder: (_, settings, _) => ExpansionTile(
          leading: const Icon(Icons.aspect_ratio),
          title: Text(t.plus_scale_ui),
          subtitle: Text(settings.desktopScale == 0 ? t.plus_adaptive : '${settings.desktopScale}%'),
          children: [
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final scale in desktopScales)
                ChoiceChip(
                  label: Text(scale == 0 ? t.plus_adaptive : '$scale%'),
                  selected: scale == settings.desktopScale,
                  onSelected: (_) => settings.setDesktopScale(scale),
                ),
            ]),
          ],
        )),
      ExpansionTile(
        leading: const Icon(Icons.visibility_outlined),
        title: Text(t.plus_visibility),
        children: [
          Consumer<SettingsController>(builder: (_, settings, _) => Column(children: [
            SwitchListTile(
              title: Text(t.support),
              value: settings.showSupport,
              onChanged: (v) => settings.setPlusLinks(support: v),
            ),
            SwitchListTile(
              title: Text(t.about_app),
              value: settings.showAbout,
              onChanged: (v) => settings.setPlusLinks(about: v),
            ),
          ])),
        ],
      ),
    ]);

  }
}

class PlusLinks extends StatelessWidget {
  const PlusLinks({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    return Column(children: [
      TextButton.icon(
        icon: const Icon(Icons.gavel_outlined),
        label: Text('GPLv3 · ${t.about_credits}'),
        onPressed: () => AppNavigator.push(const AboutPage(legalOnly: true)),
      ),
    ]);
  }
}

class AboutPage extends StatefulWidget {
  const AboutPage({super.key, this.legalOnly = false});
  final bool legalOnly;

  @override
  State<AboutPage> createState() => _AboutPageState();
}

class _AboutPageState extends State<AboutPage> {
  final _info = PackageInfo.fromPlatform();

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final theme = Theme.of(context);
    Widget link(String title, String url) => ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(title),
      trailing: const Icon(Icons.open_in_new),
      onTap: () => SettingsActions.openUrl(context, url),
    );
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => AppNavigator.pop()),
        title: Text(widget.legalOnly ? t.about_credits : t.about_app),
      ),
      body: SafeArea(child: Center(child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 640),
        child: ListView(padding: const EdgeInsets.all(24), children: [
          if (!widget.legalOnly) ...[
            Image.asset('assets/icon.png', height: 76, width: 76),
            const SizedBox(height: 24),
            Text('Streak Plus', style: theme.textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w800)),
            FutureBuilder<PackageInfo>(future: _info, builder: (_, info) =>
              Text(info.hasData ? 'Dev · v${info.data!.version}' : 'Dev')),
            const SizedBox(height: 18),
            Text(t.plus_story, style: theme.textTheme.bodyLarge),
            const SizedBox(height: 18),
            Text(t.plus_ai, style: theme.textTheme.bodyMedium),
            link('GitHub · @Kerlinson', '$kGitHubUrl/tree/dev'),
            link(t.plus_changes, '$kGitHubUrl/commits/dev'),
            const Divider(),
          ],
          Text(t.plus_based, style: theme.textTheme.titleMedium),
          link('Streak · @InlitX', kOriginalUrl),
          Text(t.about_credits_body),
          const SizedBox(height: 16),
          InkWell(
            onTap: () => SettingsActions.openUrl(context, '$kGitHubUrl/blob/dev/LICENSE'),
            child: Text(t.about_legal),
          ),
          link('GNU GPLv3', '$kGitHubUrl/blob/dev/LICENSE'),
          link('§ 7(b) · InlitX', '$kGitHubUrl/blob/dev/ADDITIONAL_TERMS.md'),
        ]),
      ))),
    );
  }
}
