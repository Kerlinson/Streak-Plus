# Streak Plus 04.8

- Settings: the visual layout picker has one entry point per page. Today and Tasks
  each have their own persisted shortcut preference. When a shortcut is hidden,
  the same picker is available from Appearance. Automatic is labeled App style.
  Today retains the separate calendar mode and its period controls.
- Classic segmented settings use a single option sheet from the entire row,
  with the current value visible and the explanatory text in that sheet.
- Focus: Android can repeat vibration when waiting for acknowledgment. Cancel
  vibration when the user opens an end/extend confirmation or leaves the page.
  Discard closes the current round without saving a session. Earlier completed
  Pomodoro rounds are not removed. The +1 min control is optional and confirmed
  in the focus screen. The Android notification no longer extends silently.
- Focus subtasks wrap long text. Existing task and reward undo behavior remains.
- Reward and achievement editors use a full-screen route and keep the original
  validation and balance logic. Statistics shortcuts and the achievements page
  no longer show a reward balance.

Device checks: vibration with screen locked, foreground/background transitions,
large font, task layout picker visibility, and phone back navigation.
