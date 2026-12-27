# Streak Plus 04.5 — Presentation preferences

Default styles remain unchanged until the user chooses a different layout.
All settings use stable, untranslated IDs in LocalStore. Backup exports include
the new keys. There is no change to the habit completion or coin ledger model.

## Modules
- `PresentationPreferences`: layout names, tab ordering and startup fallback.
- `PresentationSettings`: two independent layout choices and navigation editor.
- `HomeShell`: uses visible tabs, with More providing access to hidden tabs.
  Settings remains accessible. Custom navigation in the minimal style uses the
  ordinary bottom bar on small screens.
- `PresentationHabitList`: alternate daily habit renderers; delegates actions
  to HomePage. Automatic retains the original heatmap and style-specific UI.
- `TodoTile` and `TodosPage`: compact/minimal rows and grouped two-column grid.
  Custom task layouts use tiles instead of paper folders.
- `AgendaFilter`: independent type, status and category/label filters.
  Empty sets match all; filters never create new free-time gaps.
- `AgendaFilterSheet`: editing filters with explicit Apply and Clear.
- `DayTimelinePage`: daily timeline, seven-day overview and existing expanded
  monthly calendar. Week rows open their day; the month shows a selected day.

New UI text is localized in English and Portuguese; other locales fall back
to English for new strings. Settings are reversible and do not delete data.
Rewards and room currencies are unchanged.
