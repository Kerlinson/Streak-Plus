import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import '../state/todos_controller.dart';
import '../data/todo.dart';

String unlimitedTitle(BuildContext context, Todo t) {
  final count = context
      .watch<TodosController>()
      .history(t.id)
      .where((r) => r.date == AppClock.today().dayKey)
      .length;
  return '${t.title}  ∞  ${count}× ${Localizations.localeOf(context).languageCode == "pt" ? "hoje" : "today"}';
}
