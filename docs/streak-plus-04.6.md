# Streak Plus 04.6 — Focus

The existing FocusController remains the source of truth for the timer,
history and native notification actions. No history or reward balance is reset.

- Habit serialization now supports `focusLongBreakMinutes` (-1 inherits
  the global default; 0 disables the long break) and `focusCycleRounds`
  (0 inherits the global value; explicit values 2–12). Old records inherit.
- `FocusIntervals` is a small pure model for calculating the effective
  interval/cycle. At start the resolved cycle is saved with the active timer;
  edits to global/habit settings do not change a running round. Switching
  habits during a break preserves the current cycle.
- `FocusIntervalEditor` is shared by habit edit, habit focus defaults and
  Focus setup. Global options are saved for free sessions.
- `FocusAlertPreferences` stores independent end-of-focus/end-of-break
  audio, vibration and an alert volume separate from background audio.
  Android's native fallback uses stable notification channels; background
  sound loudness and vibration remain subject to system settings.
  Silent desktop mode suppresses the separate sounding end notification.
- `FocusPhaseOverview` and the Desk Island panel use the controller's
  absolute phase end time; paused/waiting states intentionally show no ETA.
- Windows's existing tray integration receives timer snapshots; pause,
  resume, continue and end route through the same action dispatcher as
  notification buttons. The tray remains optional and Windows-specific.
- Time credit uses an in-memory claim and persisted counted flag for each
  saved session piece, to prevent duplicate callbacks and repeated undo.
  The habit and focus stores are separate, so an interruption between
  their writes is not a transactional guarantee.
- Existing timer styles, audio tracks, background scenes and manual controls
  are preserved. No new audio assets are included.

English and Portuguese strings are provided; other locales fall back to
English for new labels. Android and Linux builds are the test targets.
Windows native tray changes require a real Windows build and device test.
