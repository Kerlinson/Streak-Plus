import 'package:flutter/material.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/features/habits/widgets/color_picker.dart';
import 'package:streak/app/theme/app_tokens.dart';

const _key = 'plusFilterStyle';
final _refresh = ValueNotifier(0);
String filterTitle(BuildContext c) =>
    Localizations.localeOf(c).languageCode == 'pt'
    ? 'Estilo dos filtros'
    : 'Filter style';

class StreakFilter extends StatelessWidget {
  const StreakFilter({
    super.key,
    required this.label,
    required this.selected,
    required this.onSelected,
    this.avatar,
    this.accent,
    this.preview,
    this.hold,
    this.iconColor,
  });
  final Widget label;
  final Widget? avatar;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final VoidCallback? hold;
  final Color? accent, iconColor;
  final Map<String, dynamic>? preview;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _refresh,
    builder: (context, _, _) {
      final data = preview ?? LocalStore.settingMap(_key);
      final p = selected ? 'on' : 'off';
      final scheme = Theme.of(context).colorScheme;
      Color pick(String key, Color fallback) =>
          data['$p$key'] is int && data['$p$key'] != -1
          ? Color(data['$p$key'])
          : fallback;
      final bg =
          pick(
            'bg',
            selected
                ? accent ?? scheme.primary
                : scheme.surfaceContainerHighest,
          ).withValues(
            alpha: (data['${p}alpha'] as num? ?? 1).toDouble().clamp(0.0, 1.0),
          );
      final base = Color.alphaBlend(bg, scheme.surface);
      final automatic = base.computeLuminance() > .179
          ? Colors.black
          : Colors.white;
      final fg = pick(
        'fg',
        !selected && data['offfg'] == null && data['offbg'] == null
            ? context.tokens.muted
            : automatic,
      );
      final icon = pick('icon', selected ? fg : iconColor ?? fg);
      final chip = ChoiceChip(
        label: label,
        selected: selected,
        onSelected: onSelected,
        avatar: avatar == null
            ? null
            : IconTheme(
                data: IconThemeData(color: icon, size: 15),
                child: avatar!,
              ),
        showCheckmark: false,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        color: WidgetStatePropertyAll(bg),
        surfaceTintColor: Colors.transparent,
        labelStyle: TextStyle(
          color: fg,
          fontSize: 13,
          fontWeight: FontWeight.w700,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 9),
        labelPadding: const EdgeInsets.symmetric(horizontal: 8),
        materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
        visualDensity: VisualDensity.standard,
        chipAnimationStyle: ChipAnimationStyle(
          selectAnimation: AnimationStyle(
            duration: Duration(
              milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 120,
            ),
          ),
        ),
      );
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 40),
        child: hold == null
            ? chip
            : GestureDetector(onLongPress: hold, child: chip),
      );
    },
  );
}

class FilterStylePage extends StatefulWidget {
  const FilterStylePage({super.key});
  @override
  State<FilterStylePage> createState() => _StyleState();
}

class _StyleState extends State<FilterStylePage> {
  final draft = LocalStore.settingMap(_key);
  String p = 'on';
  bool saving = false;
  String t(String a, String b) =>
      Localizations.localeOf(context).languageCode == 'pt' ? a : b;
  Future<void> choose(String field, Color initial) async {
    final key = '$p$field';
    var color = draft[key] is int ? Color(draft[key]) : initial;
    final value = await showModalBottomSheet<Color>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: StatefulBuilder(
            builder: (c, update) => Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                ColorPicker(
                  selected: color,
                  onSelected: (v) => update(() => color = v),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(c, color),
                  child: const Text('OK'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    if (value != null && mounted) setState(() => draft[key] = value.toARGB32());
  }

  Widget palette(String title, String field, Color initial) {
    final k = '$p$field';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ListTile(
          title: Text(title),
          trailing: CircleAvatar(
            radius: 12,
            backgroundColor: draft[k] is int ? Color(draft[k]) : initial,
          ),
          onTap: () => choose(field, initial),
        ),
        Wrap(
          spacing: 6,
          children: [
            for (final (v, name) in [
              (null, field == 'bg' ? t('Tema', 'Theme') : 'Auto'),
              (Colors.white, t('Branco', 'White')),
              (Colors.black, t('Preto', 'Black')),
            ])
              ChoiceChip(
                label: Text(name),
                selected: (draft[k] ?? -1) == (v?.toARGB32() ?? -1),
                onSelected: (_) => setState(() {
                  if (v == null) {
                    if (field == 'fg' && p == 'off') {
                      draft[k] = -1;
                    } else {
                      draft.remove(k);
                    }
                  } else {
                    draft[k] = v.toARGB32();
                  }
                }),
              ),
            IconButton(
              tooltip: t('Outra cor', 'Custom color'),
              onPressed: () => choose(field, initial),
              icon: const Icon(Icons.palette_outlined),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final alpha = (draft['${p}alpha'] as num? ?? 1).toDouble();
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        title: Text(filterTitle(context)),
        actions: [
          TextButton(
            onPressed: saving
                ? null
                : () async {
                    setState(() => saving = true);
                    try {
                      await LocalStore.writeSetting(
                        _key,
                        Map<String, dynamic>.of(draft),
                      );
                      _refresh.value++;
                      if (context.mounted) Navigator.pop(context);
                    } finally {
                      if (mounted) setState(() => saving = false);
                    }
                  },
            child: Text(t('Salvar', 'Save')),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Text(t('PRÉVIA', 'PREVIEW')),
            for (final options in [
              [
                t('Todos', 'All'),
                t('Aprendizado', 'Learning'),
                t('Pessoal', 'Personal'),
              ],
              [t('Hoje', 'Today'), t('Semana', 'Week'), t('Mês', 'Month')],
            ])
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    for (final (i, name) in options.indexed)
                      StreakFilter(
                        label: Text(name),
                        selected: i == 0,
                        preview: draft,
                        avatar: i == 0
                            ? const Icon(Icons.layers_outlined)
                            : null,
                        onSelected: (_) =>
                            setState(() => p = i == 0 ? 'on' : 'off'),
                      ),
                  ],
                ),
              ),
            const SizedBox(height: 20),
            SegmentedButton<String>(
              segments: [
                ButtonSegment(
                  value: 'on',
                  label: Text(t('Selecionado', 'Selected')),
                ),
                ButtonSegment(value: 'off', label: Text(t('Normal', 'Normal'))),
              ],
              selected: {p},
              onSelectionChanged: (s) => setState(() => p = s.first),
            ),
            palette(
              t('Fundo', 'Background'),
              'bg',
              p == 'on' ? cs.primary : cs.surfaceContainerHighest,
            ),
            ListTile(
              title: Text(t('Opacidade do fundo', 'Background opacity')),
              trailing: Text('${(alpha * 100).round()}%'),
            ),
            Slider(
              value: alpha,
              divisions: 100,
              onChanged: (v) => setState(() => draft['${p}alpha'] = v),
            ),
            palette(t('Texto', 'Text'), 'fg', cs.onSurface),
            palette(t('Ícones', 'Icons'), 'icon', cs.onSurface),
            const SizedBox(height: 20),
            OutlinedButton(
              onPressed: () => setState(draft.clear),
              child: Text(t('Restaurar padrão', 'Reset defaults')),
            ),
          ],
        ),
      ),
    );
  }
}
