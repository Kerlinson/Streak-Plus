import 'package:streak/core/database/local_store.dart';
import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/utils/responsive.dart';

Duration get deletionDuration => Duration(seconds: LocalStore.setting('plusDeleteSeconds',5).clamp(2,10).toInt());
final deletionNotices = ValueNotifier<int>(0);

Future<SnackBarClosedReason> showDeletionNotice(
  BuildContext context, {
  required String title,
  VoidCallback? onUndo,
}) {
  final theme = Theme.of(context);
  final colors = theme.colorScheme;
  final compact = hasSideRail(context) || MediaQuery.viewInsetsOf(context).bottom > 0;
  ScaffoldMessenger.of(context).clearSnackBars();
  final bar = ScaffoldMessenger.of(context).showSnackBar(SnackBar(
    duration: deletionDuration,
    persist: false,
    behavior: SnackBarBehavior.floating,
    margin: EdgeInsets.fromLTRB(16, 8, 16, compact ? 12 : 98),
    backgroundColor: colors.primary,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    content: Row(children: [
      Icon(LucideIcons.info, color: colors.onPrimary, size: 20),
      const SizedBox(width: 12),
      Expanded(child: Text(title, style: theme.textTheme.titleSmall?.copyWith(color: colors.onPrimary))),
    ]),
    action: SnackBarAction(label: context.l10n.undo, textColor: colors.onPrimary,
        onPressed: onUndo ?? () {}),
  ));
  deletionNotices.value++;
  return bar.closed.whenComplete(() => deletionNotices.value--);
}
