import 'package:flutter_test/flutter_test.dart';
import 'package:streak/features/focus/data/focus_alert_preferences.dart';
import 'package:streak/features/focus/state/focus_controller.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();

  test('task layout selector is removed while habit selector persists', () async {
    final settings = SettingsController();
    expect(settings.todayLayoutShortcut, isTrue);
    expect(settings.todoLayoutShortcut, isFalse);
    await settings.setLayoutShortcut(false, habits: true);
    expect(settings.todoLayoutShortcut, isFalse);
    settings.dispose();
    await coldStart();
    final restored = SettingsController();
    addTearDown(restored.dispose);
    expect(restored.todayLayoutShortcut, isFalse);
    expect(restored.todoLayoutShortcut, isFalse);
  });

  test('repeat vibration and minute visibility survive restart', () async {
    expect(FocusAlertPreferences.load().repeatVibration, isFalse);
    expect(FocusAlertPreferences.load().showMinute, isTrue);
    await const FocusAlertPreferences(repeatVibration: true, showMinute: false).save();
    await coldStart();
    expect(FocusAlertPreferences.load().repeatVibration, isTrue);
    expect(FocusAlertPreferences.load().showMinute, isFalse);
  });

  test('alert duration and alarm volume survive restart', () async {
    await const FocusAlertPreferences(seconds: 45, overrideVolume: true, volume: .5).save();
    await coldStart();
    final saved = FocusAlertPreferences.load();
    expect(saved.seconds, 45);
    expect(saved.overrideVolume, isTrue);
    expect(saved.restoreVolume, isTrue);
    expect(saved.volume, .5);
    await saved.copyWith(seconds: 0).save();
    expect(FocusAlertPreferences.load().seconds, 0);
  });

  test('discard does not write a focus session', () async {
    final focus = FocusController();
    addTearDown(focus.dispose);
    focus.start(habitId: '', targetMinutes: 5, breakMinutes: 0);
    final result = await focus.stop(completed: false, discard: true,
        at: DateTime.now().add(const Duration(minutes: 2)));
    expect(result, isNull);
    expect(focus.sessions, isEmpty);
    expect(focus.isActive, isFalse);
  });
}
