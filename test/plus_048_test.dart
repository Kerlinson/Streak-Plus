import 'package:flutter_test/flutter_test.dart';
import 'package:streak/features/focus/data/focus_alert_preferences.dart';
import 'package:streak/features/focus/state/focus_controller.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'support/app_harness.dart';

void main() {
  useEmptyStore();

  test('layout selectors are independent and remain set after restart', () async {
    final settings = SettingsController();
    expect(settings.todayLayoutShortcut, isTrue);
    expect(settings.todoLayoutShortcut, isTrue);
    await settings.setLayoutShortcut(false, habits: true);
    expect(settings.todoLayoutShortcut, isTrue);
    settings.dispose();
    await coldStart();
    final restored = SettingsController();
    addTearDown(restored.dispose);
    expect(restored.todayLayoutShortcut, isFalse);
    expect(restored.todoLayoutShortcut, isTrue);
  });

  test('repeat vibration and minute visibility survive restart', () async {
    expect(FocusAlertPreferences.load().repeatVibration, isFalse);
    expect(FocusAlertPreferences.load().showMinute, isTrue);
    await const FocusAlertPreferences(repeatVibration: true, showMinute: false).save();
    await coldStart();
    expect(FocusAlertPreferences.load().repeatVibration, isTrue);
    expect(FocusAlertPreferences.load().showMinute, isFalse);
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
