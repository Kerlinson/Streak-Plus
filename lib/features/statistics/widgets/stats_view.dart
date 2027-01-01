import 'package:flutter/material.dart';
import 'package:streak/core/widgets/return_top.dart';
import 'package:streak/features/habits/data/habit.dart';

class StatsView extends StatelessWidget {
  const StatsView({
    super.key,
    required this.habits,
    required this.choose,
    required this.filters,
    required this.year,
    required this.children,
    required this.padding,
  });
  final List<Habit> habits;
  final ValueChanged<String?> choose;
  final Widget filters, year;
  final List<Widget> children;
  final EdgeInsetsGeometry padding;
  @override
  Widget build(BuildContext context) {
    final header = Material(
      color: Colors.transparent,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            filters,
            year,
          ],
        ),
      ),
    );
    final compact = MediaQuery.sizeOf(context).height < 420;
    return Column(
      children: [
        if (!compact) header,
        Expanded(
          child: ReturnTop(
            child: ListView(
              padding: padding,
              children: [if (compact) header, ...children],
            ),
          ),
        ),
      ],
    );
  }
}
