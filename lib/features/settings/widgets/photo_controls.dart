import 'package:flutter/material.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/features/settings/data/photo_style.dart';

class PhotoSlider extends StatelessWidget {
  const PhotoSlider(
    this.label,
    this.value,
    this.change, {
    super.key,
    this.min = 0,
    this.max = 100,
    this.unit = '%',
  });
  final String label, unit;
  final double min, max, value;
  final ValueChanged<double> change;
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Row(
        children: [
          Expanded(child: Text(label)),
          Text('${value.round()}$unit'),
        ],
      ),
      Slider(
        value: value,
        min: min,
        max: max,
        divisions: (max - min).round(),
        onChanged: change,
      ),
    ],
  );
}

class PhotoControls extends StatelessWidget {
  const PhotoControls({super.key, required this.style, required this.change});
  final PhotoStyle style;
  final ValueChanged<PhotoStyle> change;
  @override
  Widget build(BuildContext context) {
    final t = context.l10n;
    return Column(
      children: [
        Text(t.plus_drag_photo),
        const SizedBox(height: 12),
        PhotoSlider(
          t.plus_zoom_photo,
          style.zoom * 100,
          (v) => change(style.set('zoom', v / 100)),
          min: 100,
          max: 300,
        ),
        PhotoSlider(
          t.plus_rotation,
          style.angle,
          (v) => change(style.set('angle', v)),
          min: -180,
          max: 180,
          unit: '°',
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final d in [-90, 90])
              OutlinedButton(
                onPressed: () => change(style.rotate(d.toDouble())),
                child: Text('${d > 0 ? '+' : ''}$d°'),
              ),
            IconButton(
              tooltip: t.plus_mirror_x,
              icon: const Icon(Icons.flip),
              isSelected: style.flag('flipX'),
              onPressed: () => change(style.set('flipX', !style.flag('flipX'))),
            ),
            IconButton(
              tooltip: t.plus_mirror_y,
              icon: const RotatedBox(quarterTurns: 1, child: Icon(Icons.flip)),
              isSelected: style.flag('flipY'),
              onPressed: () => change(style.set('flipY', !style.flag('flipY'))),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          children: [
            for (final fit in [false, true])
              ChoiceChip(
                label: Text(fit ? t.plus_contain_fit : t.plus_cover_fit),
                selected: style.flag('fit') == fit,
                onSelected: (_) => change(style.set('fit', fit)),
              ),
          ],
        ),
        TextButton(
          onPressed: () => change(style.resetFrame()),
          child: Text(t.plus_reset_photo),
        ),
      ],
    );
  }
}

class MovablePhoto extends StatelessWidget {
  const MovablePhoto({
    super.key,
    required this.child,
    required this.style,
    required this.change,
  });
  final Widget child;
  final PhotoStyle style;
  final ValueChanged<PhotoStyle> change;
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (_, box) => GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanUpdate: (event) => change(
        style.move(
          Offset(
            event.delta.dx * 2 / box.maxWidth,
            event.delta.dy * 2 / box.maxHeight,
          ),
        ),
      ),
      child: child,
    ),
  );
}
