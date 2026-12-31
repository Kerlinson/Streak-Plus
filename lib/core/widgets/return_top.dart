import 'package:flutter/material.dart';

class ReturnTop extends StatefulWidget {
  const ReturnTop({super.key, required this.child, this.bottom = 100});
  final Widget child;
  final double bottom;
  @override
  State<ReturnTop> createState() => _ReturnTopState();
}

class _ReturnTopState extends State<ReturnTop> {
  ScrollableState? target;
  @override
  Widget build(BuildContext context) {
    return NotificationListener<ScrollNotification>(
      onNotification: (n) {
        if (n.depth == 0 &&
            n.metrics.axis == Axis.vertical &&
            n.context != null) {
          final next = n.metrics.pixels > 300
              ? Scrollable.maybeOf(n.context!)
              : null;
          if (next != target) setState(() => target = next);
        }
        return false;
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          widget.child,
          if (target != null && MediaQuery.viewInsetsOf(context).bottom == 0)
            PositionedDirectional(
              end: 16,
              bottom: widget.bottom,
              child: SafeArea(
                top: false,
                child: IconButton.filledTonal(
                  tooltip: Localizations.localeOf(context).languageCode == 'pt'
                      ? 'Voltar ao topo'
                      : 'Back to top',
                  icon: const Icon(Icons.arrow_upward),
                  onPressed: () {
                    final state = target;
                    if (state == null || !state.mounted) return;
                    final pos = state.position;
                    if (MediaQuery.disableAnimationsOf(context)) {
                      pos.jumpTo(pos.minScrollExtent);
                    } else {
                      pos.animateTo(
                        pos.minScrollExtent,
                        duration: const Duration(milliseconds: 300),
                        curve: Curves.easeOutCubic,
                      );
                    }
                  },
                ),
              ),
            ),
        ],
      ),
    );
  }
}
