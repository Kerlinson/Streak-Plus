import 'dart:io';
import 'package:flutter/services.dart';

Future<bool> vibrateForFocus({bool repeat = false}) async {
  try {
    if (Platform.isAndroid) {
      return await const MethodChannel('streak/focus_vibration')
          .invokeMethod<bool>('pulse', {'repeat': repeat}) ?? false;
    }
    if (Platform.isIOS) {
      await HapticFeedback.vibrate();
      return true;
    }
  } on PlatformException {
    return false;
  } on MissingPluginException {
    return false;
  }
  return false;
}

Future<void> stopFocusVibration() async {
  if (!Platform.isAndroid) return;
  try {
    await const MethodChannel('streak/focus_vibration').invokeMethod<void>('cancel');
  } on PlatformException {
    // Vibration is optional on unsupported devices.
  } on MissingPluginException {
    // Desktop and test hosts do not implement this channel.
  }
}
