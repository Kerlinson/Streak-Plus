import 'package:intl/intl.dart';
import 'package:streak/features/focus/data/focus_session.dart';
import 'package:streak/services/focus_service.dart';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:streak/services/notification_service.dart';

class DesktopWindow {
  const DesktopWindow._();

  static const _channel = MethodChannel('streak/window');

  static final away = ValueNotifier<bool>(false);

  static bool? _tray;
  static bool? _autostart;
  static bool _listening = false;
  static Future<void> Function(FocusAction)? onFocusAction;
  static Map<String, Object>? _focusTray;
  static String? _lastTrayTooltip;
  static bool _trayUpdating = false;

  static void _listen() {
    if (_listening) return;
    _listening = true;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'away') away.value = call.arguments == true;
      if (call.method == 'focusAction' && call.arguments is String) {
        await onFocusAction?.call(FocusAction(kind: call.arguments as String, at: DateTime.now()));
      }
      return null;
    });
  }

  static Future<void> setAutostart(bool on) async {
    if (!Platform.isWindows || _autostart == on) return;
    final fresh = _autostart != null;
    _autostart = on;
    if (!on && !fresh) return;
    try {
      await _channel.invokeMethod<void>('autostart', {
        'on': on,
        'fresh': fresh,
      });
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  static Future<void> setTray(bool on) async {
    if (!Platform.isWindows || _tray == on) return;
    _listen();
    _tray = on;
    try {
      final strings = await NotificationService().localizations();
      await _channel.invokeMethod<void>('tray', {
        'on': on,
        'open': strings.desk_island_open,
        'quit': strings.tray_quit,
      });
      if (on) { _lastTrayTooltip = null; await _sendFocusTray(); }
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }

  static Future<void> updateFocusTray({
    required bool active, required String title, required int seconds,
    required bool running, required bool isBreak, required bool waits,
    required bool finished, required bool pomodoro, required DateTime? endAt,
  }) async {
    if (!Platform.isWindows) return;
    final strings = await NotificationService().localizations();
    final status = waits ? strings.focus_continue
        : finished ? strings.focus_target_reached
        : !running ? strings.focus_paused
        : isBreak ? strings.focus_break : strings.focus_notif_running;
    final time = endAt == null ? '' : DateFormat.Hm().format(endAt);
    final next = time.isEmpty ? '' : ' · ${pomodoro && !isBreak ? strings.focus_break : strings.plus_focus_phase_end} $time';
    final heading = title.isEmpty ? strings.focus : title;
    final tooltip = active ? '$heading\n$status · ${formatDuration(seconds)}$next' : 'Streak';
    _focusTray = {
      'active': active, 'tooltip': tooltip,
      'action': waits ? FocusAction.next : finished ? '' : running ? FocusAction.pause : FocusAction.resume,
      'actionLabel': waits ? strings.focus_continue : running ? strings.focus_pause : strings.focus_resume,
      'stopLabel': strings.focus_end,
    };
    await _sendFocusTray();
  }

  static Future<void> _sendFocusTray() async {
    final payload = _focusTray;
    if (_tray != true || payload == null || _trayUpdating) return;
    final signature = payload.toString();
    if (signature == _lastTrayTooltip) return;
    _trayUpdating = true;
    try {
      await _channel.invokeMethod<void>('focusTray', payload);
      _lastTrayTooltip = signature;
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    } finally {
      _trayUpdating = false;
    }
    if (_focusTray.toString() != signature) await _sendFocusTray();
  }

  static Future<void> setFullscreen(bool on) async {
    if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) return;
    try {
      await _channel.invokeMethod<void>('fullscreen', on);
    } on PlatformException {
      return;
    } on MissingPluginException {
      return;
    }
  }
}
