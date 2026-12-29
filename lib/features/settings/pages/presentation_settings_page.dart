import 'package:flutter/material.dart';
import '../../habits/widgets/today_layout_sheet.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:provider/provider.dart';
import 'package:streak/core/i18n/l10n.dart';
import 'package:streak/core/routing/app_navigator.dart';
import 'package:streak/features/settings/data/presentation_preferences.dart';
import 'package:streak/features/settings/state/settings_controller.dart';

String layoutLabel(BuildContext context, ItemLayout layout) => switch (layout) {
  ItemLayout.automatic => context.l10n.plus_layout_auto,
  ItemLayout.list => context.l10n.plus_layout_list,
  ItemLayout.compact => context.l10n.plus_layout_compact,
  ItemLayout.grid => context.l10n.plus_layout_grid,
  ItemLayout.minimal => context.l10n.plus_layout_minimal,
};

String tabLabel(BuildContext context, String tab) => switch (tab) {
  'today' => context.l10n.today,
  'todos' => context.l10n.todos,
  'plan' => context.l10n.plan_tab,
  'dates' => 'Datas',
  'stats' => context.l10n.statistics,
  _ => context.l10n.settings,
};

class PresentationSettings extends StatelessWidget {
  const PresentationSettings({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final t = context.l10n;
    final pt = Localizations.localeOf(context).languageCode == 'pt';
    Widget layout(bool habits) {
      final value = habits ? settings.habitLayout : settings.todoLayout;
      final label = habits && settings.autoToday || !habits && value == ItemLayout.automatic
          ? (pt ? 'Estilo do app' : 'App style')
          : habits && value == ItemLayout.automatic
              ? (pt ? 'Calendário' : 'Calendar')
              : layoutLabel(context, value);
      return ListTile(
        leading: Icon(habits ? LucideIcons.layoutGrid : LucideIcons.listChecks),
        title: Text(habits ? t.plus_layout_habits : t.plus_layout_todos),
        subtitle: Text(label),
        trailing: const Icon(LucideIcons.chevronRight),
        onTap: () => showItemLayouts(context, habits: habits),
      );
    }
    return Column(children: [
      SwitchListTile(
        title: Text(pt ? 'Seletor na tela Hoje' : 'Layout selector in Today'),
        value: settings.todayLayoutShortcut,
        onChanged: (v) => settings.setLayoutShortcut(v, habits: true),
      ),
      if (settings.todosEnabled) SwitchListTile(
        title: Text(pt ? 'Seletor na tela Tarefa' : 'Layout selector in Tasks'),
        value: settings.todoLayoutShortcut,
        onChanged: (v) => settings.setLayoutShortcut(v, habits: false),
      ),
      if (!settings.todayLayoutShortcut) layout(true),
      if (settings.todosEnabled && !settings.todoLayoutShortcut) layout(false),
      ListTile(
        leading: const Icon(LucideIcons.menu),
        title: Text(t.plus_navigation),
        trailing: const Icon(LucideIcons.chevronRight),
        onTap: () => AppNavigator.push(const NavigationSettingsPage()),
      ),
    ]);
  }
}

class NavigationSettingsPage extends StatelessWidget {
  const NavigationSettingsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final t = context.l10n;
    final tabs = settings.tabOrder;
    final visible = settings.visibleTabs;
    return Scaffold(
      appBar: AppBar(title: Text(t.plus_navigation)),
      body: SafeArea(child: ReorderableListView(
        padding: const EdgeInsets.all(16),
        buildDefaultDragHandles: false,
        header: Padding(padding: const EdgeInsets.only(bottom: 12),
          child: Text(t.plus_navigation_hint)),
        onReorder: (from, to) {
          final order = tabs.toList();
          if (to > from) to--;
          order.insert(to, order.removeAt(from));
          settings.setTabOrder(order);
        },
        footer: Column(children: [
          const SizedBox(height: 16),
          Wrap(spacing:6,children:[for(final item in visible)Chip(label:Text(tabLabel(context,item)))]),
          ListTile(
            title: Text(t.plus_initial_tab),
            trailing: DropdownButton<String>(
              value: PresentationPreferences.initial(settings.initialTab, visible),
              items: [
                for (final tab in visible)
                  DropdownMenuItem(value: tab, child: Text(tabLabel(context, tab))),
              ],
              onChanged: (tab) { if (tab != null) settings.setInitialTab(tab); },
            ),
          ),
          OutlinedButton(onPressed: settings.resetNavigation,
            child: Text(t.widget_cfg_reset)),
        ]),
        children: [
          for (final (index, tab) in tabs.indexed)
            Card(key: ValueKey(tab), child: ListTile(
              leading: ReorderableDragStartListener(index: index,
                child: const Padding(padding: EdgeInsets.all(8), child: Icon(LucideIcons.gripVertical))),
              title: Text(tabLabel(context, tab)),
              subtitle: !settings.tabAvailable(tab) ? Text(t.plus_resource_disabled) : null,
              trailing: tab == 'settings'
                  ? const Icon(LucideIcons.lock)
                  : Switch(value: settings.tabVisible(tab), onChanged: (v) => settings.setTabVisible(tab, v)),
            )),
        ],
      )),
    );
  }
}
