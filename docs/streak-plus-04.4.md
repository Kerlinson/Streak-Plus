# Streak Plus 04.4 — implementation notes

Changes are independent of the reward economy wherever possible. The upstream
habit model, form, store, and existing theme are reused.

## Habit presets

- `features/habits/data/habit_presets.dart` stores reusable configurations
  in the settings store under `plusHabitPresetsV1`.
- `features/habits/pages/habit_presets_page.dart` provides creation, editing,
  selection, and deletion with undo. The existing habit form is reused through
  its optional save callback. The preset entry appears in new-habit forms and
  the existing preset preferences.
- Persistent history, task links, absolute start dates and local media are
  excluded. Each instantiated habit receives its own ID. The backup settings
  allowlist includes custom presets and visibility preferences.

## Color and automatic limit completion

- `features/habits/data/category_color.dart` is a pure function that applies
  a category color only when the user enables following. The controller uses
  it when loading, creating and updating habits. Manual colors remain intact.
- Edits preserve the current habit's history and first close elapsed opted-in
  maximum-limit days. An elapsed day with an actual measurement is never
  overwritten. Ordinary positive habits are not automatically marked done.

## Undo and localization

- Manual clearing of completed tasks now uses the existing task undo flow.
- Categories unlink affected habits and can restore their original links.
- Notes are hidden until the undo window expires so attachments are not deleted
  before the action becomes final.
- Reward deletions can be undone for eight seconds only if the stored reward
  state has not changed, to avoid losing newer purchases or settings.
- The new text and icon group titles are centralized in English and Portuguese
  ARB resources; other locales use the normal generated localization fallback.
- Permanent automatic cleanup and account-wide resets remain separate from
  manual deletion. No new automatic data-deletion policy is added.

## Verification

`flutter analyze --no-fatal-infos`, `flutter test`, Android ARM64 and Linux x86_64
builds use the existing dev workflow. `test/plus_presets_test.dart` exercises
configuration isolation, category color resolution and the reward undo guard.
