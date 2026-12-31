import 'package:streak/core/widgets/streak_filter.dart';
import 'package:flutter/material.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/features/habits/pages/habit_details_page.dart';
import 'package:provider/provider.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/core/extensions/inset_extensions.dart';
import 'package:streak/features/habits/data/habit.dart';
import 'package:streak/features/habits/data/period_report.dart';
import 'package:streak/features/habits/state/habits_controller.dart';
import 'package:streak/features/habits/state/notes_controller.dart';
import 'package:streak/features/focus/state/focus_controller.dart';
import 'package:streak/features/rewards/rewards.dart';
import 'package:streak/features/settings/state/settings_controller.dart';
import 'package:streak/core/express/express_page.dart';
import 'package:streak/core/minimal/minimal_kit.dart';

String _t(BuildContext c, String pt, String en) =>
    Localizations.localeOf(c).languageCode == 'pt' ? pt : en;
String _date(BuildContext c, DateTime d) =>
    MaterialLocalizations.of(c).formatCompactDate(d);
DateTime? _day(dynamic n) => n is int ? epochDayDate(n) : null;
Future<DateTime?> _pick(BuildContext c, DateTime start, DateTime initial) =>
    showDatePicker(
      context: c,
      firstDate: start,
      lastDate: DateTime(maxYear(start, initial), 12, 31),
      initialDate: initial.isBefore(start) ? start : initial,
    );
int maxYear(DateTime a, DateTime b) => (a.year > b.year ? a.year : b.year) + 50;
Future<String?> _input(
  BuildContext c,
  String title,
  String initial, {
  bool number = false,
}) async {
  var text = initial;
  return showDialog<String>(
    context: c,
    builder: (d) => AlertDialog(
      title: Text(title),
      content: TextFormField(
        initialValue: initial,
        autofocus: true,
        maxLength: number ? 5 : 40,
        keyboardType: number ? TextInputType.number : TextInputType.text,
        onChanged: (v) => text = v.trim(),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(d),
          child: Text(MaterialLocalizations.of(c).cancelButtonLabel),
        ),
        FilledButton(
          onPressed: () {
            if (!number || (int.tryParse(text) ?? 0) > 0)
              Navigator.pop(d, text);
          },
          child: const Text('OK'),
        ),
      ],
    ),
  );
}

class PeriodSettings extends StatelessWidget {
  const PeriodSettings({
    super.key,
    required this.start,
    required this.value,
    required this.onChanged,
  });
  final DateTime start;
  final PeriodData value;
  final ValueChanged<PeriodData> onChanged;
  @override
  Widget build(BuildContext context) {
    String t(String p, String e) => _t(context, p, e);
    final first = _day(value['from']) ?? start;
    final end = _day(value['end']);
    final goal = value['goal'] as int?;
    void change(String key, dynamic v) => onChanged({...value, key: v});
    return Card(
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          SwitchListTile(
            secondary: const Icon(LucideIcons.calendar),
 subtitle:Text(t('Defina a duração do hábito.','Set the habit duration.')),
            title: Text(t('Data-alvo', 'Target date')),
            value: end != null,
            onChanged: (v) {
              if (v) {
                onChanged({
                  ...value,
                  'end': first.addDays(59).epochDay,
                  'goal': 80,
                });
              } else {
                onChanged(
                  {...value}
                    ..remove('end')
                    ..remove('goal')
                    ..remove('from')
                    ..remove('auto'),
                );
              }
            },
          ),
          if (end != null) ...[
            const Divider(indent:16,endIndent:16),
 Text(t('Início', 'Start') + ' · ' + _date(context, first)),
            Wrap(
              spacing: 8,
              children: [
                ActionChip(
                  label: Text(_date(context, end)),
                  onPressed: () async {
                    final d = await _pick(context, first, end);
                    if (d != null) change('end', d.epochDay);
                  },
                ),
                ActionChip(
                  label: Text(
                    '${end.epochDay - first.epochDay + 1} ' + t('dias', 'days'),
                  ),
                  onPressed: () async {
                    final n = await _input(
                      context,
                      t('Duração em dias', 'Duration in days'),
                      (end.epochDay - first.epochDay + 1).toString(),
                      number: true,
                    );
                    if (n != null)
                      change('end', first.epochDay + int.parse(n) - 1);
                  },
                ),
              ],
            ),
            Wrap(spacing:6,children:[for(final days in [7,30,60,90]) ChoiceChip(label:Text('$days '+t('dias','days')),selected:end.epochDay-first.epochDay+1==days,onSelected:(_)=>change('end',first.epochDay+days-1))]),
            SwitchListTile(
              title: Text(
                t('Meta de conclusão', 'Completion goal') +
                    (goal == null ? '' : ' · $goal%'),
              ),
              value: goal != null,
              onChanged: (v) => change('goal', v ? 80 : null),
            ),
            if (goal != null)
              Slider(
                min: 1,
                max: 100,
                divisions: 99,
                value: goal.toDouble(),
                onChanged: (v) => change('goal', v.round()),
              ),
            SwitchListTile(
              title: Text(t('Arquivar ao encerrar', 'Archive at end')),
              subtitle: Text(
                t(
                  'Desative para decidir no fim do período.',
                  'Turn off to decide at the end.',
                ),
              ),
              value: value['auto'] == true,
              onChanged: (v) => change('auto', v),
            ),
          ],
        ],
      ),
    );
  }
}

bool inGroup(Habit h, String? group) =>
    group == null ||
    group == 'c:${h.category}' ||
    group == 'f:${h.period["folder"]}';

class PeriodGroups extends StatelessWidget {
  const PeriodGroups(this.habits, this.group, this.pick, {super.key});
  final List<Habit> habits;
  final String? group;
  final ValueChanged<String?> pick;
  @override
  Widget build(BuildContext context) {
    final options = <String?, String>{
      null: _t(context, 'Todas', 'All'),
      for (final h in habits)
        if (h.category.isNotEmpty) 'c:${h.category}': context.categoryLabel(h.category),
      for (final h in habits)
        if (h.period['folder'] != null)
          'f:${h.period["folder"]}': h.period['folder'],
    };
    if (options.length == 1 && group == null) return const SizedBox.shrink();
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      child: Row(
        children: [
          for (final entry in options.entries)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: StreakFilter(
                avatar: entry.key?.startsWith('f:') == true
                    ? const Icon(LucideIcons.folder, size: 16)
                    : null,
                label: Text(entry.value),
                selected: entry.key == group,
                onSelected: (_) => pick(entry.key),
              ),
            ),
        ],
      ),
    );
  }
}

void openReport(Habit h) {
  AppNavigator.push(h.isArchived ? HabitDetailsPage(habitId:h.id) : _Report(h.id));
}

class ArchiveSummary extends StatelessWidget {
  const ArchiveSummary(this.h, {super.key});
  final Habit h;
  @override
  Widget build(BuildContext context) {
    final r = PeriodReport(h);
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        LucideIcons.chartColumn,
        color: Theme.of(context).colorScheme.primary,
      ),
      title: Text(_t(context, 'Ver estatísticas', 'View statistics')),
      subtitle: Text(
        [
          if (h.category.isNotEmpty) context.categoryLabel(h.category),
          if (h.period['folder'] != null) h.period['folder'],
          '${r.done}/${r.total}',
          if (r.total > 0) '${r.percent}%',
        ].join(' · '),
      ),
      trailing: const Icon(LucideIcons.chevronRight),
      onTap: () => openReport(h),
    );
  }
}

Widget _page(BuildContext c, String title, List<Widget> children) {
  final s = c.watch<SettingsController>();
  if (s.isExpressStyle)
    return ExpressScaffold(title: title, children: children);
  return Scaffold(
    appBar: AppBar(title: s.isMinimalStyle ? null : Text(title)),
    body: ListView(
      padding: c.pagePadding(16, 8, 16, 32),
      children: [
        if (s.isMinimalStyle) MinimalTitle(title: title),
        ...children,
      ],
    ),
  );
}

class PeriodLink extends StatelessWidget {
  const PeriodLink({super.key, this.awards = false});
  final bool awards;
  @override
  Widget build(BuildContext context) {
    final list = context.watch<HabitsController>().withArchived;
    if (!list.any(
      (h) => awards
          ? _wins(h).isNotEmpty
          : h.isArchived || h.period['end'] != null || _cycles(h).isNotEmpty,
    ))
      return const SizedBox.shrink();
    final title = awards
        ? _t(context, 'Metas alcançadas', 'Goals reached')
        : _t(context, 'Histórico de hábitos', 'Habit history');
    return ListTile(
      leading: Icon(awards ? LucideIcons.trophy : LucideIcons.chartColumn),
      title: Text(title),
      trailing: const Icon(LucideIcons.chevronRight),
      onTap: () => AppNavigator.push(_History(awards, title)),
    );
  }
}

List _cycles(Habit h) => h.period['cycles'] as List? ?? const [];
Iterable _wins(Habit h) => _cycles(h).where((m) => m['won'] == true);

class _History extends StatefulWidget {
  const _History(this.awards, this.title);
  final bool awards;
  final String title;
  @override
  State<_History> createState() => _HistoryState();
}

class _HistoryState extends State<_History> {
  int index = 2;
  String? group;
  @override
  Widget build(BuildContext context) {
    String t(String p, String e) => _t(context, p, e);
    final HabitsController controller = context.watch<HabitsController>();
    final all = <Habit>[
      ...controller.habits,
      ...controller.archived,
    ].where((h) => !widget.awards || _wins(h).isNotEmpty).toList();
    final rows = all
        .where(
          (h) =>
              inGroup(h, group) && (index == 2 || h.isArchived == (index == 1)),
        )
        .toList();
    return _page(context, widget.title, [
      if (!widget.awards)
        Wrap(
          spacing: 8,
          children: [
            for (final e in [
              t('Ativos', 'Active'),
              t('Arquivados', 'Archived'),
              t('Todos', 'All'),
            ].indexed)
              StreakFilter(
                label: Text(e.$2),
                selected: index == e.$1,
                onSelected: (_) => setState(() => index = e.$1),
              ),
          ],
        ),
      PeriodGroups(all, group, (v) => setState(() => group = v)),
      if (rows.isEmpty) Center(child: Text(t('Sem registros', 'No records'))),
      for (final h in rows)
        if (widget.awards)
          for (final m in _wins(h).toList().reversed) _result(context, h, m)
        else
          Card(
            child: ListTile(
              title: Text(h.name),
              subtitle: Text(
                [
                  if (h.category.isNotEmpty) context.categoryLabel(h.category),
                  if (h.isArchived) t('Arquivado', 'Archived'),
                ].join(' · '),
              ),
              trailing: const Icon(LucideIcons.chartColumn),
              onTap: () => openReport(h),
            ),
          ),
    ]);
  }
}

String _tier(BuildContext c,int score)=>switch(score){
 100=>_t(c,'Diamante','Diamond'),
 >=90=>_t(c,'Ouro','Gold'),
 >=80=>_t(c,'Prata','Silver'),
 >=70=>_t(c,'Bronze','Bronze'),
 _=>_t(c,'Meta alcançada','Goal reached'),
};
Widget _result(BuildContext c, Habit h, dynamic m) => Card(
  child: ListTile(
    leading: Icon(
      m['won'] == true && Rewards.load().achievementsEnabled
          ? LucideIcons.trophy
          : LucideIcons.chartColumn,
      color: Theme.of(c).colorScheme.primary,
    ),
    title: Text(m['won']==true&&Rewards.load().achievementsEnabled?h.name+' · '+_tier(c,m['percent']):h.name),
    subtitle: Text(
      '${_date(c, epochDayDate(m["start"]))} – ${_date(c, epochDayDate(m["end"]))}\n${m["done"]}/${m["total"]} · ${m["percent"]}%',
    ),
    onTap: () => openReport(h),
  ),
);
Future<void> organizeArchive(BuildContext c, Habit h) async {
  final HabitsController ctrl = c.read<HabitsController>();
  String t(String p, String e) => _t(c, p, e);
  final folders = ctrl.withArchived
      .map((v) => v.period['folder'])
      .whereType<String>()
      .toSet();
  final old = h.period['folder'] as String?;
  final choice = await showModalBottomSheet<String>(
    context: c,
    showDragHandle: true,
    builder: (d) => SafeArea(
      child: ListView(
        shrinkWrap: true,
        children: [
          ListTile(
            title: Text(t('Coleção no arquivo', 'Archive collection')),
            subtitle: Text(c.categoryLabel(h.category)),
          ),
          for (final name in ['', ...folders])
            ListTile(
              title: Text(
                name.isEmpty ? t('Sem coleção', 'No collection') : name,
              ),
              selected: name == (old ?? ''),
              onTap: () => Navigator.pop(d, '=$name'),
            ),
          ListTile(
            leading: const Icon(Icons.add),
            title: Text(t('Nova coleção', 'New collection')),
            onTap: () => Navigator.pop(d, '+'),
          ),
          if (old != null) ...[
            ListTile(
              leading: const Icon(Icons.edit_outlined),
              title: Text(t('Renomear coleção', 'Rename collection')),
              onTap: () => Navigator.pop(d, '~'),
            ),
            ListTile(
              leading: const Icon(Icons.folder_delete_outlined),
              title: Text(
                t(
                  'Excluir coleção e manter hábitos',
                  'Remove collection and keep habits',
                ),
              ),
              onTap: () => Navigator.pop(d, '-'),
            ),
          ],
        ],
      ),
    ),
  );
  if (choice == null || !c.mounted) return;
  final batch = choice == '~' || choice == '-';
  final name = choice == '-'
      ? ''
      : choice.startsWith('=')
      ? choice.substring(1)
      : await _input(
          c,
          t('Nome da coleção', 'Collection name'),
          batch ? old! : '',
        );
  if (name == null || name.isEmpty && (choice == '+' || choice == '~')) return;
  for (final item in ctrl.withArchived.toList()) {
    if (batch ? item.period['folder'] != old : item.id != h.id) continue;
    final value = <String, dynamic>{...item.period}..remove('folder');
    if (name.isNotEmpty) value['folder'] = name;
    await ctrl.savePeriod(item.id, value);
  }
}

class _Report extends StatefulWidget {
  const _Report(this.id);
  final String id;
  @override
  State<_Report> createState() => _ReportState();
}

class _ReportState extends State<_Report> {
  int tab = 0;
  DateTime? month;
  @override
  Widget build(BuildContext context) {
    final HabitsController ctrl = context.watch<HabitsController>();
    final h = ctrl.byId(widget.id);
    if (h == null) return const SizedBox.shrink();
    final r = PeriodReport(h);
    String t(String p, String e) => _t(context, p, e);
    final color = Theme.of(context).colorScheme.primary;
    final m = month ?? DateTime(r.end.year, r.end.month);
    final loc = MaterialLocalizations.of(context);
    final notes = context.watch<NotesController>().byDate(habitId: h.id);
    final seconds = context
        .watch<FocusController>()
        .sessions
        .where(
          (s) => s.habitId == h.id && s.startedAt.epochDay <= r.end.epochDay,
        )
        .fold<int>(0, (a, s) => a + s.seconds);
    return _page(context, h.name, [
      Text(
        [
          if (h.isArchived) t('Arquivado', 'Archived'),
          h.category,
          if (h.period['folder'] != null) h.period['folder'],
        ].where((v) => v != '').join(' · '),
      ),
      Text('${_date(context, r.start)} – ${_date(context, r.end)}'),
      const SizedBox(height: 12),
      Wrap(
        spacing: 6,
        children: [
          for (final e in [
            t('Resumo', 'Summary'),
            t('Calendário', 'Calendar'),
            t('Notas', 'Notes'),
          ].indexed)
            StreakFilter(
              label: Text(e.$2),
              selected: tab == e.$1,
              onSelected: (_) => setState(() => tab = e.$1),
            ),
        ],
      ),
      if (tab == 0) ...[
        Card(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 18),
            child: Column(
              children: [
                SizedBox.square(
                  dimension: 106,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CircularProgressIndicator(
                          value: r.total == 0 ? 0 : r.done / r.total,
                          strokeWidth: 9,
                          backgroundColor: color.withValues(alpha: 0.15),
                        ),
                      ),
                      Text(
                        r.total == 0 ? '—' : '${r.percent}%',
                        style: Theme.of(context).textTheme.headlineSmall,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '${r.done} / ${r.total} ' + t('conclusões', 'completions'),
                ),
                ListTile(
                  leading: const Icon(LucideIcons.chartColumn),
                  title: Text(t('Melhor sequência', 'Best streak')),
                  trailing: Text(
                    '${r.best} ' +
                        (h.interval == HabitInterval.weekly
                            ? t('semanas', 'weeks')
                            : h.interval == HabitInterval.monthly
                            ? t('meses', 'months')
                            : t('dias', 'days')),
                  ),
                ),
                ListTile(
                  leading: const Icon(Icons.timer_outlined),
                  title: Text(t('Tempo de foco', 'Focus time')),
                  trailing: Text(
                    '${seconds ~/ 3600} h ${seconds ~/ 60 % 60} min',
                  ),
                ),
              ],
            ),
          ),
        ),
        if (!h.isArchived && h.period['end'] != null)
          FilledButton(
            onPressed: () => _finish(context, h, ctrl, manual: true),
            child: Text(t('Encerrar período', 'End period')),
          ),
        if (h.isArchived) ...[
          ListTile(
            leading: const Icon(LucideIcons.folder),
            title: Text(t('Organizar arquivo', 'Organize archive')),
            onTap: () => organizeArchive(context, h),
          ),
          OutlinedButton.icon(
            icon: const Icon(LucideIcons.rotateCcw),
            onPressed: () => ctrl.restore(h.id),
            label: Text(t('Restaurar hábito', 'Restore habit')),
          ),
        ],
        for (final v in _cycles(h).reversed)
          IgnorePointer(child: _result(context, h, v)),
      ] else if (tab == 1) ...[
        Row(
          children: [
            IconButton(
              onPressed: DateTime(m.year, m.month).epochDay > r.start.epochDay
                  ? () => setState(() => month = DateTime(m.year, m.month - 1))
                  : null,
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(loc.formatMonthYear(m), textAlign: TextAlign.center),
            ),
            IconButton(
              onPressed:
                  DateTime(m.year, m.month + 1).epochDay <= r.end.epochDay
                  ? () => setState(() => month = DateTime(m.year, m.month + 1))
                  : null,
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            for (var i = 0; i < 7; i++)
              Center(
                child: Text(loc.narrowWeekdays[(i + Habit.weekStart) % 7]),
              ),
            for (var i = 0; i < (m.weekday - Habit.weekStart + 7) % 7; i++)
              const SizedBox.shrink(),
            for (var i = 1; i <= DateTime(m.year, m.month + 1, 0).day; i++)
              Center(
                child: CircleAvatar(
                  radius: 17,
                  backgroundColor: r.days[m.epochDay + i - 1] == true
                      ? color
                      : Colors.transparent,
                  foregroundColor: r.days[m.epochDay + i - 1] == true
                      ? Theme.of(context).colorScheme.onPrimary
                      : !r.days.containsKey(m.epochDay + i - 1)
                      ? Theme.of(context).disabledColor
                      : Theme.of(context).colorScheme.onSurface,
                  child: Text('$i'),
                ),
              ),
          ],
        ),
        Text(
          t(
            'Dias destacados indicam conclusões.',
            'Highlighted days are completed.',
          ),
        ),
      ] else ...[
        if (notes.isEmpty) Text(t('Nenhuma nota', 'No notes')),
        for (final n in notes)
          Card(
            child: ListTile(title: Text(n.date), subtitle: Text(n.text)),
          ),
      ],
    ]);
  }
}

bool _busy = false;
final _later = <String>{};
void checkPeriod(BuildContext context, HabitsController ctrl) {
  if (_busy) return;
  final today = AppClock.today().epochDay;
  for (final h in ctrl.habits) {
    final end = h.period['end'] as int?;
    if (end == null || end > today || (end==today && (h.kind==HabitKind.negative || !h.isCompletedOn(AppClock.today()))) || _later.contains('${h.id}:$end:$today'))
      continue;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted ||
          _busy ||
          ModalRoute.of(context)?.isCurrent != true ||
          !TickerMode.valuesOf(context).enabled ||
          ctrl.byId(h.id) != h)
        return;
      _finish(context, h, ctrl);
    });
    break;
  }
}

Future<void> _finish(
  BuildContext c,
  Habit h,
  HabitsController ctrl, {
  bool manual = false,
}) async {
  if (_busy) return;
  _busy = true;
  try {
    String t(String p, String e) => _t(c, p, e);
    final target = h.period['end'] as int;
    final today = AppClock.today();
    final end = manual && target > today.epochDay
        ? today
        : epochDayDate(target);
    final first = _day(h.period['from']) ?? h.startedAt;
    if (first.isAfter(end)) { _later.add('${h.id}:$target:${today.epochDay}');return; }
    final r = PeriodReport(h, from: first, until: end);
    final goal = h.period['goal'] as int?;
    final won = r.meets(goal);
    final medal = won && Rewards.load().achievementsEnabled;
    final title = medal
        ? t('Meta alcançada!', 'Goal reached!')
        : t('Resumo do período', 'Period summary');
    final auto = !manual && target < today.epochDay && h.period['auto'] == true;
    final action = auto
        ? 'archive'
        : await showDialog<String>(
            context: c,
            builder: (d) => AlertDialog(
              scrollable: true,
              title: Text(title),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    medal ? LucideIcons.trophy : LucideIcons.chartColumn,
                    size: 52,
                    color: Theme.of(c).colorScheme.primary,
                  ),
                  if(medal)Text(_tier(c,r.percent)),
                  Text(
                    h.name,
                    textAlign: TextAlign.center,
                    style: Theme.of(c).textTheme.titleLarge,
                  ),
                  Text('${_date(c, first)} – ${_date(c, end)}'),
                  Text(
                    r.total == 0 ? '—' : '${r.percent}% · ${r.done}/${r.total}',
                    style: Theme.of(c).textTheme.headlineSmall,
                  ),
                  if (goal != null) Text(t('Meta', 'Goal') + ' · $goal%'),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => Navigator.pop(d, 'archive'),
                    child: Text(t('Arquivar hábito', 'Archive habit')),
                  ),
                  OutlinedButton(
                    onPressed: () => Navigator.pop(d, 'renew'),
                    child: Text(t('Definir nova data', 'Set new date')),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(d, 'continue'),
                    child: Text(
                      t('Continuar sem prazo', 'Continue without deadline'),
                    ),
                  ),
                ],
              ),
            ),
          );
    if (!c.mounted) return;
    if (action == null) {
      _later.add('${h.id}:$target:${today.epochDay}');
      return;
    }
    final p = {...h.period}
      ..remove('end')
      ..remove('from')
      ..remove('goal')
      ..remove('auto');
    p['cycles'] = [
      ..._cycles(h).where((v) => v['end'] != end.epochDay),
      {
        'start': first.epochDay,
        'end': end.epochDay,
        'percent': r.percent,
        'done': r.done,
        'total': r.total,
        'won': won,
        'goal': goal,
      },
    ];
    if (action == 'renew') {
      final start = end.addDays(1);
      final initial = today.isAfter(start) ? today : start;
      final next = await _pick(c, initial, initial.addDays(29));
      if (next == null) return;
      p.addAll({'end': next.epochDay, 'from': start.epochDay, 'goal': goal});
    }
    if (ctrl.byId(h.id) != h) return;
    await ctrl.savePeriod(h.id, p);
    if (action == 'archive') await ctrl.archive(h.id, through:end);
    if (auto && c.mounted)
      ScaffoldMessenger.of(c).showSnackBar(
        SnackBar(
          content: Text('$title · ${h.name} · ${r.percent}%'),
          action: SnackBarAction(
            label: t('Ver', 'View'),
            onPressed: () => openReport(h),
          ),
        ),
      );
  } finally {
    _busy = false;
  }
}
