import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/features/focus/state/focus_controller.dart';

/// A compact status row shared by the normal focus screen and its smaller
/// desktop companion. A prediction only exists while the clock is running.
class FocusPhaseOverview extends StatelessWidget {
  const FocusPhaseOverview({super.key, required this.focus, required this.accent, this.compact = false});
  final bool compact;
  final FocusController focus;
  final Color accent;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(animation: focus,
    builder: (context, _) {
      if (!focus.isActive) return const SizedBox.shrink();
      final t = context.l10n;
      final end = focus.phaseEndsAt;
      final when = end == null ? null : MaterialLocalizations.of(context).formatTimeOfDay(
        TimeOfDay.fromDateTime(end),
        alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context));
      final status = focus.isAwaiting || focus.switchIn > 0 ? t.focus_continue
          : focus.isFinished ? t.focus_target_reached
          : !focus.isRunning ? (Localizations.localeOf(context).languageCode == 'pt' ? 'Pausado' : t.focus_paused)
          : focus.isLongBreak ? t.focus_long_break
          : focus.isBreak ? t.focus_break : t.focus_notif_running;
      final cycle = focus.isPomodoro
          ? '${(focus.round - 1) % focus.cycleRounds + 1}/${focus.cycleRounds}' : '';
      if (compact) {
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(color: Colors.black38, borderRadius: BorderRadius.circular(30),
            border: Border.all(color: accent)),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(!focus.isRunning ? Icons.pause : focus.isBreak ? LucideIcons.coffee : LucideIcons.timer, color: accent, size: 19),
            const SizedBox(width: 8),
            Flexible(child: Text([status, if (cycle.isNotEmpty) cycle].join(' · '),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15))),
          ]),
        );
      }
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 4),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(color: Colors.black.withValues(alpha: .48),
          border: Border.all(color: accent.withValues(alpha: .25)),
          borderRadius: BorderRadius.circular(16)),
        child: Row(children: [
          Icon(focus.isBreak ? LucideIcons.coffee : LucideIcons.timer,
            size: 18, color: accent),
          const SizedBox(width: 8),
          Expanded(child: Text([status, if (cycle.isNotEmpty) cycle].join(' · '),
            maxLines: 1, overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.white, fontSize: 13))),
          if (when != null) Flexible(child: Text(
            '${focus.isPomodoro && !focus.isBreak ? t.focus_break : t.plus_focus_phase_end} $when',
            maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.end,
            style: const TextStyle(color: Colors.white70, fontSize: 12))),
        ]),
      );
    });
}
