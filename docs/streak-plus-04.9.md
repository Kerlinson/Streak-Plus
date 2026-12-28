# Streak Plus 04.9 — Daily progress and navigation

- `Habit.dailyProgressOn` computes the daily target fraction, clamped to 100%,
  without altering recorded amounts or the existing historical consistency.
  Maximum goals show the consumed fraction (zero may be a successful log);
  exceeding a maximum retains the red warning and the actual amount.
- The monthly card calendar shows recorded quantities when cells have space;
  accessible day descriptions include the recorded amount.
- Named Focus routes are single-instance across desktop pane and root, including
  rapid taps. The setup and running Focus pages retain their separate routes.
- Today no longer extends scrolling content underneath its app bar.
- Reward locking uses the habit form's shared FlagGroup with section spacing.
- Habit removal still commits only after the undo window expires. Its floating
  banner reserves space above the mobile bottom navigation.
- Tasks have independent All / Today / Week / Month filters. Incomplete overdue
  tasks remain visible; undated pending tasks appear under All. Week follows
  the user's week start. This does not modify stored tasks or recurrence.
- Weekly agenda highlights and expands the selected day, scrolls to it when
  available, and offers a separate action for the full day view.

No database migration, timer redesign, Syncthing changes, or new permissions.
Android and Linux test builds are requested by the existing dev workflow.
Real-device checks: rapid Focus taps in split and mobile views, calendar cells,
undo with keyboard and bottom navigation, task filters with tags, Agenda selection.

## 04.9.1 — Test corrections

The monthly regression test now uses the numbered card calendar, and the task
date assertion is scoped to the task card rather than the new period filter.
An additional widget test exercises the Today filter and the All reset.
No production code, database, workflow, or packaging changes are needed for
these test corrections. The Linux job still requires all tests to pass before
it builds and packages the AppImage.
