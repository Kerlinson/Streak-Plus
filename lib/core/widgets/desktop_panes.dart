import 'package:flutter/widgets.dart';

/// Keep both branches mounted across resizes, but paint only the active one
/// in narrow windows. The detail navigator can still receive the first push.
class DesktopPanes extends StatelessWidget {
  const DesktopPanes({
    super.key,
    required this.rail,
    required this.list,
    required this.divider,
    required this.detail,
    required this.open,
    required this.split,
    this.dashboard = false,
  });

  final Widget rail, list, divider, detail;
  final bool open, split, dashboard;

  static const railWidth = 96.0;
  static const listWidth = 440.0;
  static const contentWidth = 760.0;

  @override
  Widget build(BuildContext context) {
    final hideList = !split && open;
    final hideDetail = !split && !open;
    return Row(
      children: [
        SizedBox(width: railWidth, child: rail),
        Expanded(
          child: LayoutBuilder(
            builder: (context, bounds) {
              final left = split ? listWidth : bounds.maxWidth;
              final right = split ? bounds.maxWidth - listWidth - 1 : left;
              return Row(
                children: [
                  _region(list, left, hideList, wide: dashboard),
                  SizedBox(width: split ? 1 : 0, child: divider),
                  _region(detail, right, hideDetail),
                ],
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _region(Widget child, double width, bool hidden, {bool wide = false}) => Offstage(
        offstage: hidden,
        child: ExcludeFocus(
          excluding: hidden,
          child: SizedBox(
            width: width,
            child: Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: wide ? 1280 : contentWidth),
                child: SizedBox.expand(child: child),
              ),
            ),
          ),
        ),
      );
}
