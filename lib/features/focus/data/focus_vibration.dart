import 'dart:io';
import 'package:flutter/services.dart';

Future<bool> vibrateForFocus() async {
  try {
    if (Platform.isAndroid) {
      return await const MethodChannel('streak/focus_vibration')
          .invokeMethod<bool>('pulse') ?? false;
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
