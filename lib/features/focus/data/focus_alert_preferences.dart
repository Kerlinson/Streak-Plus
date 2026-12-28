import 'package:streak/core/database/local_store.dart';

class FocusAlertPreferences {
  const FocusAlertPreferences({
    this.focusSound = true, this.breakSound = true,
    this.vibration = false, this.breakVibration, this.volume = 0.9,
  });

  final bool focusSound, breakSound, vibration;
  final bool? breakVibration;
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
      volume: volume is num && volume.isFinite
          ? volume.toDouble().clamp(0.0, 1.0) : 0.9,
    );
  }

  FocusAlertPreferences copyWith({bool? focusSound, bool? breakSound,
    bool? vibration, bool? breakVibration, double? volume}) => FocusAlertPreferences(
      focusSound: focusSound ?? this.focusSound,
      breakSound: breakSound ?? this.breakSound,
      breakVibration: breakVibration ?? this.breakVibration ?? this.vibration,
      vibration: vibration ?? this.vibration,
      volume: volume ?? this.volume,
    );

  Future<void> save() => LocalStore.writeSetting(key, {
    'focusSound': focusSound, 'breakSound': breakSound,
    'vibration': vibration, 'breakVibration': vibrates(true), 'volume': volume,
  });
}
