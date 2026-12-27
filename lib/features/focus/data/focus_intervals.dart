/// A habit can inherit the global long break and cycle length independently
/// of its saved focus and short-break durations. Zero disables long breaks.
class FocusIntervals {
  const FocusIntervals({this.longBreak = -1, this.rounds = 0});

  final int longBreak;
  final int rounds;

  bool get inherits => longBreak < 0 && rounds <= 0;

  FocusIntervals resolve({required int defaultLongBreak, int defaultRounds = 4}) =>
      FocusIntervals(
        longBreak: (longBreak < 0 ? defaultLongBreak : longBreak).clamp(0, 120),
        rounds: (rounds <= 0 ? defaultRounds : rounds).clamp(2, 12),
      );

  int breakAfter(int round, int shortBreak) =>
      longBreak > 0 && rounds > 0 && round % rounds == 0 ? longBreak : shortBreak;
}
