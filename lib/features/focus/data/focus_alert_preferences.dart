import 'package:streak/core/database/local_store.dart';

class FocusAlertPreferences {
  const FocusAlertPreferences({
    this.focusSound = true, this.breakSound = true,
    this.vibration = false, this.breakVibration, this.volume = 0.9,
    this.repeatVibration = false, this.showMinute = true,
  });

  final bool focusSound, breakSound, vibration;
  final bool? breakVibration;
  final bool repeatVibration, showMinute;
  bool vibrates(bool onBreak) => onBreak ? (breakVibration ?? vibration) : vibration;
  final double volume;

  bool soundFor({required bool breakEnded}) =>
      volume > 0 && (breakEnded ? breakSound : focusSound);

  static const key = 'plusFocusAlerts';

  factory FocusAlertPreferences.load() {
    final map = LocalStore.settingMap(key);
    final volume = map['volume'];
    return FocusAlertPreferences(
      focusSound: map['focusSound'] != false,
      breakSound: map['breakSound'] != false,
      breakVibration: map['breakVibration'] is bool ? map['breakVibration'] as bool : null,
      vibration: map['vibration'] == true,
      repeatVibration: map['repeatVibration'] == true,
      showMinute: map['showMinute'] != false,
      volume: volume is num && volume.isFinite
          ? volume.toDouble().clamp(0.0, 1.0) : 0.9,
    );
  }

  FocusAlertPreferences copyWith({bool? focusSound, bool? breakSound,
    bool? vibration, bool? breakVibration, double? volume,
    bool? repeatVibration, bool? showMinute}) => FocusAlertPreferences(
      focusSound: focusSound ?? this.focusSound,
      breakSound: breakSound ?? this.breakSound,
      breakVibration: breakVibration ?? this.breakVibration ?? this.vibration,
      vibration: vibration ?? this.vibration,
      volume: volume ?? this.volume,
      repeatVibration: repeatVibration ?? this.repeatVibration,
      showMinute: showMinute ?? this.showMinute,
    );

  Future<void> save() => LocalStore.writeSetting(key, {
    'focusSound': focusSound, 'breakSound': breakSound,
    'vibration': vibration, 'breakVibration': vibrates(true), 'volume': volume,
    'repeatVibration': repeatVibration, 'showMinute': showMinute,
  });
}
