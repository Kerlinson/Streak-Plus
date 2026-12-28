# Streak Plus 04.7

- Today uses the existing style-aware layouts in automatic mode. Manual calendar
  reuses HabitHeatmap with a period anchor. Other manual lists use today's data.
  Tap the period heading to return to the current date.
- plusAutoToday and plusConfirmMark are backed up. Confirmation applies to
  manual marks in Today and the day sheet. Default is past dates only.
- askFocusDuration is opt-in per habit. Direct starts use the duration picker,
  while the full setup already gives a choice. Zero minutes means flowtime.
- Android declares VIBRATE and requests an alarm vibration. OS notification
  and interruption policies still apply. Older alert preferences inherit the
  original vibration flag for both phases.
- Keep the active-session guard. Widget tests isolate free and timed starts.
  Regression tests cover the last completed task and six-row calendar months.

Device checks: closed keyboard and open keyboard snackbars, talkback and large
text, Android screen-off alerts, desktop island size and legacy settings restore.
