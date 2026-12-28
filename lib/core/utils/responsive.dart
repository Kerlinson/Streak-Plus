import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

bool get desktopLayout => !kIsWeb &&
    const {
      TargetPlatform.linux,
      TargetPlatform.windows,
      TargetPlatform.macOS,
    }.contains(defaultTargetPlatform);

const desktopSplitWidth = 1200.0;

const phoneWidth = 560.0;

const railWidth = 640.0;

const railPageWidth = 680.0;

const splitWidth = 900.0;

const wideWidth = 1060.0;

const paneWidth = 480.0;

const compactPaneWidth = 400.0;

const detailWidth = 900.0;

const columnsWidth = 1000.0;

const tabletSide = 600.0;

bool isTablet(BuildContext context) =>
    (Platform.isAndroid || Platform.isIOS) &&
    MediaQuery.sizeOf(context).shortestSide >= tabletSide;

bool hasRoom(BuildContext context) =>
    !(Platform.isAndroid || Platform.isIOS) || isTablet(context);

bool _roomy(BuildContext context) => !Platform.isAndroid || isTablet(context);

bool isWideLayout(BuildContext context) =>
    desktopLayout
        ? MediaQuery.sizeOf(context).width >= desktopSplitWidth
        : _roomy(context) && MediaQuery.sizeOf(context).width >= splitWidth;

bool hasSideRail(BuildContext context) =>
    desktopLayout || (_roomy(context) && MediaQuery.sizeOf(context).width >= railWidth);

bool isCompactRail(BuildContext context) =>
    MediaQuery.sizeOf(context).width < wideWidth;

bool stackedRows(BuildContext context) =>
    MediaQuery.sizeOf(context).width <
    360 * MediaQuery.textScalerOf(context).scale(1);

bool stackedValue(BuildContext context, String? value) {
  if (value == null) return false;
  if (stackedRows(context)) return true;
  final painter = TextPainter(
    text: TextSpan(
      text: value,
      style: DefaultTextStyle.of(context)
          .style
          .copyWith(fontSize: 15, fontWeight: FontWeight.w600),
    ),
    textScaler: MediaQuery.textScalerOf(context),
    textDirection: Directionality.of(context),
    maxLines: 1,
  )..layout();
  final room = MediaQuery.sizeOf(context).width.clamp(0.0, railPageWidth);
  return painter.width > room * 0.4;
}

bool bareRows(BuildContext context) =>
    MediaQuery.sizeOf(context).width <
    240 * MediaQuery.textScalerOf(context).scale(1);

const desktopScales = [0, 100, 110, 125, 150];

double interfaceScale(Size size, int preference) {
  // Window dimensions are logical pixels, after system scaling. Use both
  // axes so that a short ultrawide window cannot force oversized controls.
  final horizontal = (size.width - 1200) / 2880;
  final vertical = (size.height - 640) / 1760;
  final adaptive = 1 + (horizontal < vertical ? horizontal : vertical);
  final desired = preference == 0 ? adaptive : preference / 100;
  // Retain the split at 1200 and keep small windows usable.
  final minimum = size.width >= desktopSplitWidth ? desktopSplitWidth : 560.0;
  return desired.clamp(1.0, 1.5)
      .clamp(0.0, size.width / minimum)
      .clamp(0.0, size.height / 520)
      .clamp(1.0, 1.5).toDouble();
}
