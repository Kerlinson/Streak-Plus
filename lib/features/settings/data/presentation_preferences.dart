/// Stable identifiers are used in settings and backups, never translated labels.
enum ItemLayout { automatic, list, compact, grid, minimal }

class PresentationPreferences {
  const PresentationPreferences._();

  static const tabs = ['today', 'todos', 'plan', 'stats', 'settings','dates'];

  static List<String> normalizeOrder(Iterable<String> saved) =>
      <String>{...saved.where(tabs.contains), ...tabs}.toList();

  static ItemLayout layout(String name) =>
      ItemLayout.values.where((value) => value.name == name).firstOrNull ??
      ItemLayout.automatic;

  static String initial(String requested, List<String> visible) =>
      visible.contains(requested) ? requested : visible.first;
}
