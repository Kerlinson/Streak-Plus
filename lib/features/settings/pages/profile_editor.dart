import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/widgets/cover_image.dart';
import 'package:streak/features/settings/data/photo_files.dart';
import 'package:streak/features/settings/data/photo_style.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'package:streak/features/settings/widgets/photo_controls.dart';
import 'package:streak/features/settings/widgets/photo_frame.dart';

Color _tint(BuildContext context, PhotoStyle style, String key) {
  final value = style.number(key, 0, 0, 0xffffffff.toDouble()).toInt();
  return value == 0 ? Theme.of(context).colorScheme.primary : Color(value);
}

class ProfileSummary extends StatelessWidget {
  const ProfileSummary({
    super.key,
    required this.settings,
    required this.onEdit,
  });
  final SettingsController settings;
  final VoidCallback onEdit;
  @override
  Widget build(BuildContext context) {
    final style = settings.avatar;
    return Column(
      children: [
        InkWell(
          onTap: onEdit,
          child: _Portrait(style: style, path: settings.profilePhoto),
        ),
        const SizedBox(height: 12),
        Text(
          settings.profileName.isEmpty
              ? context.l10n.default_user
              : settings.profileName,
          style: Theme.of(context).textTheme.titleLarge,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        if (style.text('bio').isNotEmpty)
          Padding(
            padding: const EdgeInsets.all(8),
            child: Text(
              style.text('bio'),
              textAlign: TextAlign.center,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        TextButton(onPressed: onEdit, child: Text(context.l10n.edit_profile)),
      ],
    );
  }
}

class _Portrait extends StatelessWidget {
  const _Portrait({required this.style, required this.path, this.change});
  final PhotoStyle style;
  final String path;
  final ValueChanged<PhotoStyle>? change;
  @override
  Widget build(BuildContext context) {
    final cover = style.flag('showCover');
    final bg = _tint(context, style, 'coverTint');
    final edge = style.number('border', 0, 0, 8);
    final radius = BorderRadius.circular(switch (style.text('shape')) {
      'square' => 0,
      'rounded' => 22,
      _ => 60,
    });
    final banner = style.text('banner');
    final mode = style.text('mode');
    final face = Container(
      width: 104,
      height: 104,
      padding: EdgeInsets.all(edge),
      decoration: BoxDecoration(
        color: _tint(context, style, 'tint'),
        borderRadius: radius,
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: ColoredBox(
          color: Theme.of(context).colorScheme.surface,
          child: CoverImage.exists(path.split('?').first)
              ? PhotoFrame(path: path, style: style)
              : Image.asset('assets/profile_default.jpg', fit: BoxFit.cover),
        ),
      ),
    );
    return SizedBox(
      width: double.infinity,
      height: cover ? 176 : 104,
      child: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          if (cover)
            Positioned(
              left: 0,
              right: 0,
              top: 0,
              height: 124,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: mode == 'image' && CoverImage.exists(banner)
                    ? CoverImage(path: banner)
                    : DecoratedBox(
                        decoration: BoxDecoration(
                          color: bg,
                          gradient: mode == 'solid'
                              ? null
                              : LinearGradient(
                                  colors: [
                                    bg,
                                    Color.lerp(bg, Colors.black, .7)!,
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                        ),
                      ),
              ),
            ),
          if (change == null)
            face
          else
            SizedBox.square(
              dimension: 104,
              child: MovablePhoto(style: style, change: change!, child: face),
            ),
        ],
      ),
    );
  }
}

class ProfileEditor extends StatefulWidget {
  const ProfileEditor({super.key});
  @override
  State<ProfileEditor> createState() => _ProfileEditorState();
}

class _ProfileEditorState extends State<ProfileEditor> {
  late final settings = context.read<SettingsController>();
  late PhotoStyle style = settings.avatar;
  late String path = settings.profilePhoto;
  late String name = settings.profileName;
  bool busy = false;
  void update(PhotoStyle v) => setState(() => style = v);
  void set(String k, Object v) => update(style.set(k, v));
  void error() => ScaffoldMessenger.of(
    context,
  ).showSnackBar(SnackBar(content: Text(context.l10n.plus_photo_error)));
  Future<void> pick(bool cover) async {
    try {
      final image = await selectPhoto();
      if (!mounted || image == null) return;
      if (cover) {
        update(style.set('mode', 'image').set('banner', image));
      } else {
        path = image;
        update(style.resetFrame());
      }
    } catch (_) {
      if (mounted) error();
    }
  }

  Future<void> save() async {
    if (busy) return;
    setState(() => busy = true);
    try {
      final banner = style.text('banner');
      final photo = path.isNotEmpty && path != settings.profilePhoto
          ? await storePhoto(path, 'profile')
          : path;
      final cover =
          banner.isNotEmpty && banner != settings.avatar.text('banner')
          ? await storePhoto(banner, 'banner')
          : banner;
      await settings.saveProfile(name, photo, style.set('banner', cover));
      if (mounted) Navigator.pop(context);
    } catch (_) {
      if (mounted) {
        setState(() => busy = false);
        error();
      }
    }
  }

  Widget palette(String key) => Wrap(
    spacing: 4,
    children: [
      for (final color in [
        Theme.of(context).colorScheme.primary,
        Colors.teal,
        Colors.deepPurple,
        Colors.amber,
        Colors.pink,
        Colors.white,
        Colors.black,
      ])
        IconButton(
          tooltip: '#${color.toARGB32().toRadixString(16).substring(2)}',
          onPressed: () => set(key, color.toARGB32()),
          icon: CircleAvatar(
            radius: 15,
            backgroundColor: color,
            child: _tint(context, style, key).toARGB32() == color.toARGB32()
                ? Icon(
                    Icons.check,
                    size: 18,
                    color: color.computeLuminance() > .4
                        ? Colors.black
                        : Colors.white,
                  )
                : null,
          ),
        ),
    ],
  );
  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    return Scaffold(
      backgroundColor: Theme.of(context).colorScheme.surface,
      appBar: AppBar(
        title: Text(t.edit_profile),
        actions: [
          TextButton(onPressed: busy ? null : save, child: Text(t.save)),
        ],
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760),
            child: AbsorbPointer(
              absorbing: busy,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  _Portrait(style: style, path: path, change: update),
                  Wrap(
                    alignment: WrapAlignment.center,
                    children: [
                      TextButton(
                        onPressed: () => pick(false),
                        child: Text(t.change_photo),
                      ),
                      if (path.isNotEmpty)
                        TextButton(
                          onPressed: () {
                            path = '';
                            update(style.resetFrame());
                          },
                          child: Text(t.plus_avatar_remove),
                        ),
                    ],
                  ),
                  if (path.isNotEmpty)
                    ExpansionTile(
                      title: Text(t.plus_frame),
                      children: [PhotoControls(style: style, change: update)],
                    ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('profile-name'),
                    initialValue: name,
                    decoration: InputDecoration(labelText: t.name),
                    onChanged: (v) => name = v,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('profile-bio'),
                    initialValue: style.text('bio'),
                    maxLength: 120,
                    decoration: InputDecoration(labelText: t.plus_profile_bio),
                    onChanged: (v) => set('bio', v),
                  ),
                  Text(t.plus_profile_shape),
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final e in {
                        '': t.plus_avatar_round,
                        'rounded': t.plus_avatar_soft,
                        'square': t.plus_avatar_square,
                      }.entries)
                        ChoiceChip(
                          label: Text(e.value),
                          selected: style.text('shape') == e.key,
                          onSelected: (_) => set('shape', e.key),
                        ),
                    ],
                  ),
                  ExpansionTile(
                    title: Text(t.plus_avatar_border),
                    children: [
                      PhotoSlider(
                        t.plus_avatar_width,
                        style.number('border', 0, 0, 8),
                        (v) => set('border', v),
                        max: 8,
                        unit: ' px',
                      ),
                      palette('tint'),
                    ],
                  ),
                  SwitchListTile(
                    title: Text(t.plus_profile_cover),
                    value: style.flag('showCover'),
                    onChanged: (v) => set('showCover', v),
                  ),
                  if (style.flag('showCover')) ...[
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final e in {
                          '': t.plus_profile_gradient,
                          'solid': t.plus_profile_color,
                          'image': t.plus_profile_picture,
                        }.entries)
                          ChoiceChip(
                            label: Text(e.value),
                            selected: style.text('mode') == e.key,
                            onSelected: (_) {
                              if (e.key == 'image' &&
                                  style.text('banner').isEmpty) {
                                pick(true);
                              } else {
                                set('mode', e.key);
                              }
                            },
                          ),
                      ],
                    ),
                    if (style.text('mode') == 'image') ...[
                      TextButton(
                        onPressed: () => pick(true),
                        child: Text(t.plus_cover_pick),
                      ),
                      TextButton(
                        onPressed: () =>
                            update(style.set('banner', '').set('mode', '')),
                        child: Text(t.plus_cover_remove),
                      ),
                    ] else
                      palette('coverTint'),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
