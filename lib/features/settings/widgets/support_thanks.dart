import 'package:flutter/material.dart';
import 'package:streak/core/i18n/l10n.dart';

class SupportThanks extends StatelessWidget {
  const SupportThanks({super.key});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.all(24),
    child: Column(children: [
      Icon(Icons.favorite_outline, color: Theme.of(context).colorScheme.primary, size: 38),
      const SizedBox(height: 12),
      Text(context.l10n.support_thanks_title, textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 8),
      Text(context.l10n.plus_story, textAlign: TextAlign.center),
    ]),
  );
}
