import 'package:flutter_test/flutter_test.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/features/focus/data/focus_alert_preferences.dart';
import 'package:streak/features/focus/data/focus_intervals.dart';
import 'package:streak/features/focus/state/focus_actions.dart';
import 'package:streak/features/focus/state/focus_controller.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/habits/state/habits_controller.dart';

import 'support/app_harness.dart';

void main() {
  useEmptyStore();

  test('intervals inherit defaults, clamp invalid values and honor disabled long break', () {
    final inherited = const FocusIntervals().resolve(defaultLongBreak: 20, defaultRounds: 3);
    expect(inherited.breakAfter(2, 5), 5);
    expect(inherited.breakAfter(3, 5), 20);
    final off = const FocusIntervals(longBreak: 0, rounds: 2).resolve(defaultLongBreak: 20);
    expect(off.breakAfter(2, 5), 5);
    expect(const FocusIntervals(longBreak: 999, rounds: 99)
      .resolve(defaultLongBreak: 0).rounds, 12);
  });

  test('habit interval settings roundtrip and active session keeps its profile', () async {
    final habit = testHabit(id: 'read', name: 'Read').copyWith(
      focusLongBreakMinutes: 12, focusCycleRounds: 2);
    final restored = Habit.fromMap(habit.toMap());
    expect(restored.focusLongBreakMinutes, 12);
    expect(restored.focusCycleRounds, 2);
    await LocalStore.writeHabit(habit);
    final focus = FocusController();
    focus.start(habitId: habit.id, targetMinutes: 25, breakMinutes: 5);
    expect(focus.cycleRounds, 2);
    expect(focus.longBreakMinutes, 12);
    await LocalStore.writeSetting('focusLongBreak', 50);
    expect(focus.longBreakMinutes, 12);
    focus.dispose();
    await coldStart();
    final resumed = FocusController();
    addTearDown(resumed.dispose);
    expect(resumed.cycleRounds, 2);
    expect(resumed.longBreakMinutes, 12);
    await resumed.stop(completed: false);
  });

  test('pause removes the wall clock prediction and resume recalculates it', () async {
    final focus = FocusController();
    addTearDown(focus.dispose);
    focus.start(habitId: '', targetMinutes: 25, breakMinutes: 5);
    final first = focus.phaseEndsAt!;
    final now = DateTime.now();
    focus.pause(at: now.add(const Duration(seconds: 10)));
    expect(focus.phaseEndsAt, isNull);
    focus.resume(at: now.add(const Duration(seconds: 70)));
    expect(focus.phaseEndsAt!.difference(first).inSeconds, closeTo(60, 1));
    await focus.stop(completed: false);
  });

  test('alert sound, vibration and volume persist independently', () async {
    await const FocusAlertPreferences(focusSound: false,
      breakSound: true, vibration: true, volume: .35).save();
    await coldStart();
    final preferences = FocusAlertPreferences.load();
    expect(preferences.soundFor(breakEnded: false), isFalse);
    expect(preferences.soundFor(breakEnded: true), isTrue);
    expect(preferences.vibration, isTrue);
    expect(preferences.volume, .35);
  });

  test('crediting the same focus session twice does not double the habit time', () async {
    final habit = testHabit(id: 'time', name: 'Time', kind: HabitKind.quantitative,
      perDayTarget: 60).copyWith(quantKind: QuantKind.time, unitLabel: 'min');
    await LocalStore.writeHabit(habit);
    final habits = HabitsController();
    final focus = FocusController();
    addTearDown(habits.dispose);
    addTearDown(focus.dispose);
    final day = AppClock.today().add(const Duration(hours: 12));
    final session = await focus.addSession(habitId: habit.id, startedAt: day, minutes: 10);
    await Future.wait([countFocusTime(habits, focus, session), countFocusTime(habits, focus, session)]);
    expect(habits.byId(habit.id)!.completions[session.countedOn.dayKey]!.count, 10);
    expect(focus.sessions.single.counted, isTrue);
    await countFocusTime(habits, focus, session, undo: true);
    expect(habits.byId(habit.id)!.completions[session.countedOn.dayKey]?.count ?? 0, 0);
    expect(focus.sessions.single.counted, isFalse);
  });
}
