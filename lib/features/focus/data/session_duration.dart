import 'package:streak/features/focus/data/focus_session.dart';

enum DurationSource { habit, recent, custom }

const maxSessionMinutes = 600;

/// Use the original target, even when a saved session ended early.
/// Zero is a valid flow session. History may be out of order after import.
int? recentSessionMinutes(Iterable<FocusSession> sessions, String habitId) {
  FocusSession? latest;
  for (final session in sessions) {
    if (session.habitId != habitId ||
        session.targetMinutes < 0 ||
        session.targetMinutes > maxSessionMinutes) {
      continue;
    }
    if (latest == null || session.startedAt.isAfter(latest.startedAt)) {
      latest = session;
    }
  }
  return latest?.targetMinutes;
}
