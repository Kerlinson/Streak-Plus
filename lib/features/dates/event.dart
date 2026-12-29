import 'dart:math';
import 'package:streak/core/extensions/date_extensions.dart';

class Event {
  Event(
    this.id,
    this.name,
    this.at, {
    this.mode = 0,
    this.interval = 1,
    this.elapsed = false,
    this.pin = false,
    this.agenda = true,
    this.lead = -1,
    this.icon = 0,
    this.color = 0,
    this.cover = '',
  });
  final String id, name, cover;
  final DateTime at;
  final int mode, interval, lead, icon, color;
  final bool elapsed, pin, agenda;
  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'at': at.toIso8601String(),
    'mode': mode,
    'interval': interval,
    'elapsed': elapsed,
    'pin': pin,
    'agenda': agenda,
    'lead': lead,
    'icon': icon,
    'color': color,
    'cover': cover,
  };
  factory Event.read(Map m) => Event(
    m['id'],
    m['name'],
    DateTime.parse(m['at']),
    mode: m['mode'],
    interval: m['interval'],
    elapsed: m['elapsed'],
    pin: m['pin'],
    agenda: m['agenda'],
    lead: m['lead'],
    icon: m['icon'],
    color: m['color'],
    cover: m['cover'],
  );
  DateTime occurrence(int n) {
    if (n == 0 || mode == 0) return at;
    if (mode == 3)
      return DateTime(
        at.year,
        at.month,
        at.day + n * interval,
        at.hour,
        at.minute,
      );
    final month = at.month + n * (mode == 1 ? 12 : 1);
    return DateTime(
      at.year,
      month,
      min(at.day, DateTime(at.year, month + 1, 0).day),
      at.hour,
      at.minute,
    );
  }

  int index(DateTime now) {
    if (mode == 0 || now.isBefore(at)) return 0;
    final n = switch (mode) {
      1 => now.year - at.year,
      2 => (now.year - at.year) * 12 + now.month - at.month,
      _ => (now.epochDay - at.epochDay) ~/ interval,
    };
    return max(0, n);
  }

  DateTime display(DateTime now) {
    final i = index(now);
    final d = occurrence(i);
    if (elapsed && i > 0 && d.isAfter(now)) return occurrence(i - 1);
    return !elapsed && d.epochDay < now.epochDay ? occurrence(i + 1) : d;
  }

  bool occurs(DateTime day) =>
      occurrence(
        index(DateTime(day.year, day.month, day.day, 23, 59)),
      ).epochDay ==
      day.epochDay;
}
