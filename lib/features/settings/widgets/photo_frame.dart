import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:streak/features/settings/data/photo_style.dart';

class PhotoFrame extends StatelessWidget {
  const PhotoFrame({
    super.key,
    required this.path,
    required this.style,
    this.wallpaper = false,
    this.preview = false,
  });
  final String path;
  final PhotoStyle style;
  final bool wallpaper, preview;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final blur = style.number('blur', 0, 0, 30);
    final shade = style.number('shade') / 100;
    final contrast = style.flag('contrast', true);
    final angle = style.angle * math.pi / 180;
    final fit = style.flag('fit');
    return RepaintBoundary(
      child: ClipRect(
        child: LayoutBuilder(
          builder: (context, box) {
            final size = box.biggest;
            final w = size.width, h = size.height;
            final c = math.cos(angle).abs(), s = math.sin(angle).abs();
            final rw = w * c + h * s, rh = h * c + w * s;
            final image = Image.file(
              File(path.split('?').first),
              fit: fit ? BoxFit.contain : BoxFit.cover,
              alignment: Alignment(-style.shift.dx, -style.shift.dy),
              gaplessPlayback: true,
              filterQuality: FilterQuality.medium,
              errorBuilder: (_, _, _) => ColoredBox(color: colors.surface),
            );
            final scale = style.zoom;
            final dx = style.shift.dx * rw * (scale - 1) / 2;
            final dy = style.shift.dy * rh * (scale - 1) / 2;
            Widget layer = OverflowBox(
              minWidth: rw,
              maxWidth: rw,
              minHeight: rh,
              maxHeight: rh,
              child: Transform.rotate(
                angle: angle,
                child: Transform.translate(
                  offset: Offset(dx, dy),
                  child: Transform.scale(
                    scaleX: style.flag('flipX') ? -scale : scale,
                    scaleY: style.flag('flipY') ? -scale : scale,
                    child: image,
                  ),
                ),
              ),
            );
            if (!wallpaper) return layer;
            if (blur > 0)
              layer = ImageFiltered(
                imageFilter: ui.ImageFilter.blur(
                  sigmaX: blur,
                  sigmaY: blur,
                  tileMode: TileMode.clamp,
                ),
                child: layer,
              );
            return ColoredBox(
              color: colors.surface,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Opacity(opacity: style.alpha, child: layer),
                  if (shade > 0)
                    ColoredBox(color: Colors.black.withValues(alpha: shade)),
                  if (contrast)
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: dark
                              ? [
                                  Colors.black.withValues(alpha: .45),
                                  Colors.black.withValues(alpha: .65),
                                ]
                              : [
                                  Colors.white.withValues(alpha: .55),
                                  Colors.white.withValues(alpha: .72),
                                ],
                        ),
                      ),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
