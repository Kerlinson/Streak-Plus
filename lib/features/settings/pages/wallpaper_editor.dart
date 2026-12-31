import 'dart:io';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/widgets/cover_image.dart';
import 'package:streak/features/settings/data/photo_style.dart';
import 'package:streak/features/settings/data/photo_files.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'package:streak/features/settings/widgets/photo_controls.dart';
import 'package:streak/features/settings/widgets/photo_frame.dart';

class WallpaperEditor extends StatefulWidget {
  const WallpaperEditor({super.key});
  @override
  State<WallpaperEditor> createState() => _WallpaperEditorState();
}

class _WallpaperEditorState extends State<WallpaperEditor> {
  late final settings = context.read<SettingsController>();
  late PhotoStyle style = settings.wallpaper;
  late String path = settings.bgImage;
  final pending = <String>{};
  bool busy = false;
  bool? dark;
  bool get night => dark ?? Theme.of(context).brightness == Brightness.dark;
  void update(PhotoStyle value) => setState(() => style = value);
  void set(String key, Object value) => update(style.set(key, value));
  void choose(String value) {
    if (!style.flag('separate') || path.isEmpty) path = value;
    if (style.flag('separate')) {
      style = style.set(night ? 'dark' : 'light', value);
    }
    setState(() {});
  }

  void error() => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(context.l10n.plus_photo_error)));
  Future<void> pick() async {
    try {
      final image = await selectPhoto();
      if (image == null || !mounted) return;
      pending.add(image);
      choose(image);
    } catch (_) {
      if (mounted) error();
    }
  }

  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final stored = <String, String>{};
      for (final p in {
        path,
        style.text('light'),
        style.text('dark'),
      }.where(pending.contains)) {
        stored[p] = await storePhoto(p, 'bg');
      }
      final main = stored[path] ?? path;
      var value = style;
      for (final key in ['light', 'dark']) {
        final p = style.text(key);
        if (stored.containsKey(p)) value = value.set(key, stored[p]!);
      }
      final recent = {
        main,
        value.text('light'),
        value.text('dark'),
        settings.bgImage,
        ...style.recent,
      }.where(CoverImage.exists).take(5).toList();
      final selected = value.pathFor(main, night);
      if (selected.isEmpty || !CoverImage.exists(selected))
        throw StateError('Invalid wallpaper');
      Object? failure;
      await precacheImage(
        FileImage(File(selected.split('?').first)),
        context,
        onError: (e, _) => failure = e,
      );
      if (!mounted) return;
      if (failure != null) throw failure!;
      await settings.saveWallpaper(main, value.set('recent', recent));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        error();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    final current = style.pathFor(path, night);
    final valid = CoverImage.exists(current);
    final theme = Theme.of(context);
    final previewTheme = night == (theme.brightness == Brightness.dark)
        ? theme
        : ThemeData(brightness: night ? Brightness.dark : Brightness.light);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        title: Text(t.app_background),
        actions: [
          if (settings.appBackground == 4)
            IconButton(
              tooltip: Localizations.localeOf(context).languageCode == 'pt'
                  ? 'Remover plano de fundo'
                  : 'Remove wallpaper',
              icon: const Icon(Icons.hide_image_outlined),
              onPressed: busy
                  ? null
                  : () async {
                      await settings.setAppBackground(0);
                      if (context.mounted) Navigator.pop(context);
                    },
            ),
          TextButton(
            onPressed: !valid || busy ? null : save,
            child: Text(t.save),
          ),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: AbsorbPointer(
              absorbing: busy,
              child: Column(
                children: [
                  if (valid)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(16),
                        child: SizedBox(
                          height: (MediaQuery.sizeOf(context).height * .25)
                              .clamp(76.0, 240.0),
                          child: Theme(
                            data: previewTheme,
                            child: MovablePhoto(
                              style: style,
                              change: update,
                              child: Stack(
                                fit: StackFit.expand,
                                children: [
                                  PhotoFrame(
                                    path: current,
                                    style: style,
                                    wallpaper: true,
                                  ),
                                  Center(
                                    child: Card(
                                      color: previewTheme
                                          .colorScheme
                                          .surfaceContainer
                                          .withValues(alpha: style.cardAlpha),
                                      child: Padding(
                                        padding: const EdgeInsets.all(12),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            const Icon(
                                              Icons.check_circle_outline,
                                            ),
                                            const SizedBox(width: 8),
                                            Flexible(
                                              child: Text(
                                                t.plus_photo_preview,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.all(16),
                      children: [
                        FilledButton.tonalIcon(
                          onPressed: pick,
                          icon: const Icon(Icons.image_outlined),
                          label: Text(t.plus_choose_image),
                        ),
                        SwitchListTile(
                          title: Text(t.plus_split_bg),
                          value: style.flag('separate'),
                          onChanged: (v) => set('separate', v),
                        ),
                        if (style.flag('separate'))
                          Wrap(
                            spacing: 8,
                            children: [
                              for (final isDark in [false, true])
                                ChoiceChip(
                                  label: Text(
                                    isDark ? t.plus_dark_bg : t.plus_light_bg,
                                  ),
                                  selected: night == isDark,
                                  onSelected: (_) =>
                                      setState(() => dark = isDark),
                                ),
                            ],
                          ),
                        if (style.recent.isNotEmpty)
                          ExpansionTile(
                            title: Text(t.plus_history_bg),
                            children: [
                              Wrap(
                                spacing: 8,
                                runSpacing: 8,
                                children: [
                                  for (final p in style.recent.where(
                                    CoverImage.exists,
                                  ))
                                    InkWell(
                                      onTap: () => choose(p),
                                      child: SizedBox.square(
                                        dimension: 64,
                                        child: CoverImage(path: p),
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        if (valid) ...[
                          const SizedBox(height: 16),
                          PhotoSlider(
                            t.plus_opacity,
                            style.alpha * 100,
                            (v) => set('opacity', v),
                          ),
                          PhotoSlider(
                            t.plus_blur,
                            style.number('blur', 0, 0, 30),
                            (v) => set('blur', v),
                            max: 30,
                            unit: ' px',
                          ),
                          PhotoSlider(
                            t.plus_shade,
                            style.number('shade'),
                            (v) => set('shade', v),
                          ),
                          PhotoSlider(
                            t.plus_cards_alpha,
                            style.cardAlpha * 100,
                            (v) => set('cards', v),
                            min: 20,
                          ),
                          SwitchListTile(
                            title: Text(t.plus_contrast),
                            value: style.flag('contrast', true),
                            onChanged: (v) => set('contrast', v),
                          ),
                          ExpansionTile(
                            title: Text(t.plus_frame),
                            children: [
                              PhotoControls(style: style, change: update),
                            ],
                          ),
                          ExpansionTile(
                            title: Text(t.plus_screens),
                            children: [
                              for (final e in {
                                'today': t.today,
                                'todos': t.todos,
                                'plan': t.plus_agenda_tab,
                                'stats': t.stats,
                                'settings': t.settings,
                                'focus': t.focus,
                              }.entries)
                                CheckboxListTile(
                                  value: style.applies(e.key),
                                  title: Text(e.value),
                                  onChanged: (v) =>
                                      set('screen.${e.key}', v == true),
                                ),
                            ],
                          ),
                          TextButton(
                            onPressed: () => update(
                              const PhotoStyle().set('recent', style.recent),
                            ),
                            child: Text(t.plus_reset_photo),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
