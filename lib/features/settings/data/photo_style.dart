import 'dart:convert';
import 'package:flutter/material.dart';

/// Small, version-tolerant preferences. Original images are never edited.
class PhotoStyle {
  const PhotoStyle([this._values = const {}]);
  final Map<String, dynamic> _values;
  factory PhotoStyle.decode(String raw) {
    try {
      final data = jsonDecode(raw);
      if (data is Map<String, dynamic>) return PhotoStyle(data);
    } on FormatException {
      /* Legacy settings have no editor data. */
    }
    return const PhotoStyle();
  }
  String encode() => jsonEncode(_values);
  PhotoStyle set(String key, Object value) =>
      PhotoStyle({..._values, key: value});
  PhotoStyle resetFrame() => PhotoStyle(
    Map.of(_values)..removeWhere(
      (key, _) => const {
        'x',
        'y',
        'zoom',
        'angle',
        'flipX',
        'flipY',
        'fit',
      }.contains(key),
    ),
  );
  double number(
    String key, [
    double fallback = 0,
    double low = 0,
    double high = 100,
  ]) {
    final v = _values[key];
    return v is num && v.isFinite ? v.clamp(low, high).toDouble() : fallback;
  }

  bool flag(String key, [bool fallback = false]) =>
      _values[key] is bool ? _values[key] : fallback;
  String text(String key) => _values[key] is String ? _values[key] : '';
  List<String> get recent => _values['recent'] is List
      ? (_values['recent'] as List).whereType<String>().take(5).toList()
      : [];
  bool applies(String tab) => flag('screen.$tab', tab != 'focus');
  String pathFor(String main, bool dark) {
    final alt = text(dark ? 'dark' : 'light');
    return flag('separate') && alt.isNotEmpty ? alt : main;
  }

  double get zoom => number('zoom', 1, 1, 3);
  double get angle => number('angle', 0, -180, 180);
  Offset get shift => Offset(number('x', 0, -1, 1), number('y', 0, -1, 1));
  PhotoStyle move(Offset delta) => set(
    'x',
    (shift.dx + delta.dx).clamp(-1, 1),
  ).set('y', (shift.dy + delta.dy).clamp(-1, 1));
  PhotoStyle rotate(double degrees) =>
      set('angle', (angle + degrees + 180) % 360 - 180);
  double get alpha => number('opacity', 100) / 100;
  double get cardAlpha => number('cards', 85, 20) / 100;
  bool get customCards => _values.containsKey('cards');
  bool get active => _values.isNotEmpty;
}
