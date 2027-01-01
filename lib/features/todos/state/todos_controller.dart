import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/extensions/date_extensions.dart';
import 'package:streak/core/utils/cover_storage.dart';
import 'package:streak/features/todos/data/todo.dart';
import 'package:streak/features/todos/data/todo_groups.dart';
import 'package:streak/features/todos/data/todo_repeat.dart';
import 'package:streak/services/check_sound.dart';
import 'package:streak/services/notification_service.dart';
import 'package:streak/services/todos_widget_service.dart';
import 'package:uuid/uuid.dart';

enum SeriesRemoval { skip, end, all }

class TodosController extends ChangeNotifier {
  TodosController() {
    _todos = LocalStore.readTodos();
    _queueCleanup();
    if (!NotificationService.armedToday('todoRemindersArmedOn')) {
      unawaited(_notifications.rescheduleTodos(_todos));
    }
  }

  final _notifications = NotificationService();

  Future<void> Function(Todo? before, Todo? after, List<Todo> todos)? onDone;

  late List<Todo> _todos;
  bool _lowFirst = LocalStore.setting('todoLowFirst', false);
  TodoSort _sort = todoSortOf(LocalStore.setting('todoSortBy', 0));

  List<Todo>? _view;
  List<TodoSection>? _sections;
  List<Todo>? _completed;
  _Tally? _tally;
  int _sectionsDay = 0;

  List<Todo> get all => _view ??= List.unmodifiable(_todos);

  _Tally get _counts => _tally ??= _Tally.of(_todos);

  @override
  void notifyListeners() {
    _view = null;
    _sections = null;
    _completed = null;
    _tally = null;
    super.notifyListeners();
  }

  Todo? byId(String id) {
    final index = _counts.at[id];
    return index == null ? null : _todos[index];
  }

  List<TodoSection> get sections {
    final today = AppClock.today();
    if (_sections == null || _sectionsDay != today.epochDay) {
      _sectionsDay = today.epochDay;
      _sections = groupPending(_todos, today, lowFirst: _lowFirst, sort: _sort);
    }
    return _sections!;
  }

  bool get lowFirst => _lowFirst;

  TodoSort get sort => _sort;

  Future<void> setOrder(TodoSort sort, {bool lowFirst = false}) async {
    if (_sort == sort && _lowFirst == lowFirst) return;
    _sort = sort;
    _lowFirst = lowFirst;
    notifyListeners();
    TodosWidgetService.syncSoon(_todos);
    await LocalStore.writeSetting('todoLowFirst', lowFirst);
    await LocalStore.writeSetting('todoSortBy', sort.index);
  }

  List<Todo> get completed => _completed ??= sortCompleted(_todos);

  int get pendingCount => _counts.pending;

  int get doneCount => _counts.done;

  void reload() {
    final before = {for (final todo in _todos) todo.id: todo};
    _todos = LocalStore.readTodos();
    _queueCleanup();
    _sort = todoSortOf(LocalStore.setting('todoSortBy', 0));
    notifyListeners();
    TodosWidgetService.syncSoon(_todos);
    unawaited(_rescheduleChanged(before));
  }

  Future<void> _rescheduleChanged(Map<String, Todo> before) async {
    final now = {for (final todo in _todos) todo.id};
    for (final id in before.keys) {
      if (!now.contains(id)) await _notifications.cancelTodo(id);
    }
    for (final todo in _todos) {
      final old = before[todo.id];
      if (old == null || _remindsDifferently(old, todo)) {
        await _notifications.scheduleTodo(todo);
      }
    }
  }

  Future<void> refresh() async {
    if (!LocalStore.todosChangedElsewhere) {
      await cleanExpired();
      if (_sectionsDay != AppClock.today().epochDay) {
        notifyListeners();
        TodosWidgetService.syncSoon(_todos);
      }
      return;
    }
    await LocalStore.reloadTodos();
    reload();
  }

  Future<Todo> create({
    required String text,
    String date = '',
    int? minutes,
    int? estimate,
    TodoPriority priority = TodoPriority.none,
    List<String> photos = const [],
    List<String> tags = const [],
    String project = '',
    List<TodoStep> steps = const [],
    int paper = -1,
    String cover = '',
    bool pinned = false,
    TodoRepeat? repeat,
    bool focusOnly = false,
    int? remindBefore,
  }) async {
    final todo = Todo(
      id: const Uuid().v4(),
      text: text.trim(),
      date: date,
      minutes: minutes,
      estimate: estimate,
      priority: priority,
      photos: photos,
      tags: tags,
      project: project,
      steps: steps,
      paper: paper,
      cover: cover,
      pinned: pinned,
      repeat: repeat,
      focusOnly: focusOnly,
      remindBefore: remindBefore,
      createdAt: DateTime.now(),
    );
    _todos.add(todo);
    notifyListeners();
    TodosWidgetService.syncSoon(_todos);
    await LocalStore.writeTodo(todo);
    await _notifications.scheduleTodo(todo);
    return todo;
  }

  Future<void> update(Todo todo) async {
    final index = _counts.at[todo.id];
    if (index == null) return;
    final before = _todos[index];
    if ((before.futureLocked || todo.futureLocked) && todo.done) return;
    if (before.futureLocked || todo.futureLocked) {
      final previous = {for (final step in before.steps) step.id: step.done};
      todo = todo.copyWith(steps: [
        for (final step in todo.steps)
          step.copyWith(done: previous[step.id] ?? false),
      ]);
    }
    if (before.done && !todo.done && before.seriesId != null) {
      return _reopen(before);
    }
    if (before.done != todo.done) unawaited(onDone?.call(before, todo, all));
    final dropped = [
      ...before.photos.where((p) => !todo.photos.contains(p)),
      if (before.cover.isNotEmpty && before.cover != todo.cover) before.cover,
    ];
    _todos[index] = todo;
    notifyListeners();
    TodosWidgetService.syncSoon(_todos);
    await LocalStore.writeTodo(todo);
    if (_remindsDifferently(before, todo)) await _notifications.scheduleTodo(todo);
    if (dropped.isNotEmpty) await CoverStorage.forgetAll(dropped);
  }

  static bool _remindsDifferently(Todo a, Todo b) =>
      a.date != b.date ||
      a.minutes != b.minutes ||
      a.remindBefore != b.remindBefore ||
      a.done != b.done ||
      a.text != b.text;

  Future<void> toggle(String id, {bool fromFocus = false}) async {
    final index = _counts.at[id];
    if (index == null) return;
    if (_todos[index].done && _todos[index].seriesId != null) {
      return _reopen(_todos[index]);
    }
    if (_todos[index].futureLocked) return;
    if (_todos[index].blocksManualCheck && !fromFocus) return;
    if (!_todos[index].done && _todos[index].repeats) {
      return _finishRepeating(index);
    }
    final done = !_todos[index].done;
    final updated = _todos[index].copyWith(
      done: done,
      doneAt: done ? DateTime.now() : null,
      clearDoneAt: !done,
    );
    if (done) CheckSound.play();
    final before = _todos[index];
    _todos[index] = updated;
    unawaited(onDone?.call(before, updated, all));
    notifyListeners();
    TodosWidgetService.syncSoon(_todos);
    await LocalStore.writeTodo(updated);
    await _notifications.scheduleTodo(updated);
  }

  List<String> skips(String id)=>List<String>.from(LocalStore.setting<List>('skips:$id',const []));
  List<Todo> history(String id) =>
      completed.where((item) => item.seriesId == id).toList();

  Future<Future<void> Function()> deleteCompletion(Todo record) async {
    if (isDeletionProtected(record)) return () async {};
    final owner = byId(record.seriesId!);
    await _reopen(record);
    final after = byId(record.seriesId!);
    return () async {
      if (byId(record.id) != null) return;
      if (owner != null && !identical(after, owner)) {
        if (!identical(byId(owner.id), after)) return;
        await update(owner);
      }
      await restore(record);
      await onDone?.call(null, record, all);
    };
  }

  Future<void> _reopen(Todo record) async {
    final restored = reopenOccurrence(_todos, record);
    notifyListeners();
    TodosWidgetService.syncSoon(_todos);
    unawaited(onDone?.call(record, null, all));
    if (restored != null) await LocalStore.writeTodo(restored);
    await LocalStore.removeTodo(record.id);
    await _notifications.cancelTodo(record.id);
    if (restored != null) await _notifications.scheduleTodo(restored);
  }

  Future<void> _finishRepeating(int index) async {
    final todo = _todos[index];
    final next = todo.nextTime(AppClock.today());
    final record = todo.doneRecord(todo.occurrenceId(const Uuid().v4()), DateTime.now(), nextDate: next.date);
    CheckSound.play();
    _todos[index] = next;
    _todos.removeWhere((t)=>t.id==record.id);
    _todos.add(record);
    notifyListeners();
    unawaited(onDone?.call(null, record, all));
    TodosWidgetService.syncSoon(_todos);
    await LocalStore.writeTodos([next, record]);
    await _notifications.scheduleTodo(next);
  }

  Future<void> toggleStep(String id, String stepId) async {
    final todo = byId(id);
    if (todo == null || todo.done || todo.futureLocked) return;
    await update(
      todo.copyWith(
        steps: [
          for (final step in todo.steps)
            step.id == stepId ? step.copyWith(done: !step.done) : step,
        ],
      ),
    );
  }

  bool isDeletionProtected(Todo todo) =>
      LocalStore.setting('protectCompletedToday', false) == true &&
      todo.done && todo.doneAt != null &&
      todo.doneAt!.toLocal().subtract(Duration(hours: AppClock.cutoffHour))
          .isSameDay(AppClock.today());

  Future<void> remove(String id, {bool allowProtected = false}) async {
    final todo = byId(id);
    if (todo == null || (!allowProtected && isDeletionProtected(todo))) return;
    final photos = [...todo.photos, if (todo.cover.isNotEmpty) todo.cover];
    _todos.remove(todo);
    notifyListeners();
    TodosWidgetService.syncSoon(_todos);
    await _notifications.cancelTodo(id);
    await LocalStore.removeTodo(id);
    await CoverStorage.forgetAll(photos);
  }

  /// Returns a single undo action for this selection, including linked history.
  Future<Future<void> Function()> removeSeries(
      List<Todo> selection, SeriesRemoval scope) async {
    final ids = selection.map((t) => t.id).toSet();
    final owners = _todos.where((t) => ids.contains(t.id) && t.repeats && !t.done)
        .map((t) => t.id).toSet();
    if (scope == SeriesRemoval.all) {
      ids.addAll(_todos.where((t) => owners.contains(t.seriesId)).map((t) => t.id));
    }
    ids.removeAll(_todos.where(isDeletionProtected).map((t) => t.id));
    final before = _todos.where((t) => ids.contains(t.id)).toList();
    final advanced = <String, Todo>{};
    if (scope == SeriesRemoval.skip) {
      for (final item in before.where((t) => owners.contains(t.id))) {
        advanced[item.id] = item.nextTime(AppClock.today(), skipping: true);
      }
    }
    final removed = ids.difference(advanced.keys.toSet());
    _todos = [
      for (final item in _todos)
        if (!removed.contains(item.id)) advanced[item.id] ?? item,
    ];
    notifyListeners();
    TodosWidgetService.syncSoon(_todos);
    if (advanced.isNotEmpty) {
      await LocalStore.writeTodos(advanced.values);
      for(final item in before.where((t)=>advanced.containsKey(t.id))){
        final key='skips:${item.id}';
        await LocalStore.writeSetting(key,[...skips(item.id),item.date]);
      }
    }
    if (removed.isNotEmpty) await LocalStore.removeTodos(removed);
    await Future.wait([
      for (final id in removed) _notifications.cancelTodo(id),
      for (final item in advanced.values) _notifications.scheduleTodo(item),
    ]);
    return () async {
      final restore = [
        for (final item in before)
          if (identical(byId(item.id), advanced[item.id])) item,
      ];
      final originals = {for (final item in restore) item.id: item};
      _todos = [
        for (final item in _todos) originals[item.id] ?? item,
        ...restore.where((item) => removed.contains(item.id)),
      ];
      notifyListeners();
      TodosWidgetService.syncSoon(_todos);
      await LocalStore.writeTodos(restore);
      for(final item in restore.where((t)=>advanced.containsKey(t.id))){
        await LocalStore.writeSetting('skips:${item.id}',skips(item.id)..remove(item.date));
      }
      for (final item in restore) {
        if (!item.done) await _notifications.scheduleTodo(item);
      }
    };
  }

  // Store complete series as a single recoverable entry.
  static const _trashKey='plusTodoTrashV1';
  List<List<Todo>> get trash {
    final raw=jsonDecode(LocalStore.setting(_trashKey,'[]')) as List;
    return raw.map((row)=>(row as List).map((m)=>Todo.fromMap(Map<String,dynamic>.from(m as Map))).toList()).where((row)=>row.isNotEmpty).toList();
  }
  Future<void> _writeTrash(List<List<Todo>> entries) async {
    await LocalStore.writeSetting(_trashKey,jsonEncode(entries.map((row)=>row.map((t)=>t.toMap()).toList()).toList()));
    notifyListeners();
  }
  Future<void> moveToTrash(List<Todo> selection) async {
    final ids=selection.map((t)=>t.id).toSet();
    final owners=_todos.where((t)=>ids.contains(t.id)&&t.repeats&&!t.done).map((t)=>t.id).toSet();
    ids.addAll(_todos.where((t)=>owners.contains(t.seriesId)).map((t)=>t.id));
    final items=_todos.where((t)=>ids.contains(t.id) && !isDeletionProtected(t)).toList();
    if(items.isEmpty)return;
    await _writeTrash([...trash,items]);
    for(final item in items) await discard(item.id);
  }
  Future<void> restoreTrash(String id) async {
    final entries=trash;
    final items=entries.firstWhere((row)=>row.first.id==id,orElse:()=>[]);
    if(items.isEmpty)return;
    // Never overwrite a newer active task.
    for(final item in items) await restore(item);
    await _writeTrash(entries.where((row)=>row.first.id!=id).toList());
  }
  Future<void> purgeTrash(String id) async {
    await _writeTrash(trash.where((row)=>row.first.id!=id).toList());
  }

  Future<void> discard(String id, {bool allowProtected = false}) async {
    final todo = byId(id);
    if (todo == null || (!allowProtected && isDeletionProtected(todo))) return;
    _todos.removeWhere((t) => t.id == id);
    notifyListeners();
    TodosWidgetService.syncSoon(_todos);
    await _notifications.cancelTodo(id);
    await LocalStore.removeTodo(id);
  }

  Future<void> restore(Todo todo) async {
    if (byId(todo.id) != null) return;
    _todos.add(todo);
    notifyListeners();
    TodosWidgetService.syncSoon(_todos);
    await LocalStore.writeTodo(todo);
    await _notifications.scheduleTodo(todo);
  }

  Future<void> restoreLinks(Set<String> ids, String id, {required bool project}) =>
      _rewrite(
        (todo) => ids.contains(todo.id) &&
            (project ? todo.project.isEmpty : !todo.tags.contains(id)),
        (todo) => project ? todo.copyWith(project: id)
            : todo.copyWith(tags: [...todo.tags, id]),
      );

  Future<void> forgetTag(String tagId) => _rewrite(
        (todo) => todo.tags.contains(tagId),
        (todo) => todo.copyWith(tags: [...todo.tags]..remove(tagId)),
      );

  Future<void> forgetProject(String projectId) => _rewrite(
        (todo) => todo.project == projectId,
        (todo) => todo.copyWith(project: ''),
      );

  Future<void> _rewrite(
    bool Function(Todo todo) touches,
    Todo Function(Todo todo) change,
  ) async {
    final changed = <Todo>[];
    for (var i = 0; i < _todos.length; i++) {
      if (!touches(_todos[i])) continue;
      _todos[i] = change(_todos[i]);
      changed.add(_todos[i]);
    }
    if (changed.isEmpty) return;
    notifyListeners();
    await LocalStore.writeTodos(changed);
  }

  int countFor(String tagId, {String? project}) =>
      _counts.tagged[(project, tagId)] ?? 0;

  int untaggedCount({String? project}) => _counts.untagged[project] ?? 0;

  int projectCount(String projectId) => _counts.projects[projectId] ?? 0;

  int get looseCount => _counts.projects[''] ?? 0;

  List<Todo> dueOn(DateTime day) => _counts.days[day.epochDay] ?? const [];

  List<Todo> plannedOn(DateTime day) {
    final exact = dueOn(day);
    final today = AppClock.today();
    final target = day.atMidnight;
    if (!target.isAfter(today)) return exact;
    final visible = exact.where((item) => item.done || item.repeat?.showFuture != false).toList();
    final ahead = <Todo>[];
    for (final todo in _todos) {
      if (todo.done || !todo.repeats || !todo.repeat!.showFuture || todo.repeat!.unlimited || !todo.due!.isBefore(target)) continue;
      var shadow = todo;
      for (var guard = 0; guard < 400 && shadow.repeats; guard++) {
        final at = shadow.due!.isBefore(today) ? today : shadow.due!;
        shadow = shadow.nextTime(at);
        final next = shadow.due!;
        if (!next.isBefore(target)) {
          if (next.epochDay == target.epochDay) ahead.add(shadow);
          break;
        }
      }
    }
    return ahead.isEmpty ? visible : [...visible, ...ahead];
  }

  Map<int, bool> plannedDays(DateTime first, int count) {
    final from = first.atMidnight;
    final end = from.addDays(count);
    final today = AppClock.today();
    final marks = <int, bool>{};
    for (var i = 0; i < count; i++) {
      final day = from.addDays(i);
      final tasks = dueOn(day).where((todo) =>
          !day.isAfter(today) || todo.done || todo.repeat?.showFuture != false);
      if (tasks.isNotEmpty) marks[day.epochDay] = tasks.any((todo) => !todo.done);
    }
    for (final todo in _todos) {
      if (todo.done || !todo.repeats || !todo.repeat!.showFuture ||
          todo.repeat!.unlimited || !todo.due!.isBefore(end)) continue;
      var shadow = todo;
      for (var guard = 0; guard < 400 && shadow.repeats; guard++) {
        final at = shadow.due!.isBefore(today) ? today : shadow.due!;
        shadow = shadow.nextTime(at);
        final next = shadow.due!;
        if (!next.isBefore(end)) break;
        if (next.isAfter(today) && !next.isBefore(from)) marks[next.epochDay] = true;
      }
    }
    return marks;
  }

  Future<void> orderVisible(List<String> ids) async {
    final pending = groupPending(_todos, AppClock.today(), sort: TodoSort.manual)
        .expand((s) => s.todos).toList();
    final byId = {for (final t in pending) t.id: t};
    final visible = ids.where(byId.containsKey).toSet();
    final queue = visible.iterator;
    final changed = <Todo>[];
    for (final (rank, original) in pending.indexed) {
      final todo = visible.contains(original.id) && queue.moveNext()
          ? byId[queue.current]! : original;
      if (todo.manualRank == rank) continue;
      final moved = todo.copyWith(manualRank: rank);
      _todos[_counts.at[todo.id]!] = moved;
      changed.add(moved);
    }
    if (changed.isNotEmpty) {
      notifyListeners();
      TodosWidgetService.syncSoon(_todos);
      await LocalStore.writeTodos(changed);
    }
    await setOrder(TodoSort.manual);
  }

  int _retention = LocalStore.setting('plusTodoRetention', 0);
  int get retention => _retention;
  bool _disposed = false;

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _queueCleanup() {
    if (_retention > 0) scheduleMicrotask(() {
      if (!_disposed) unawaited(cleanExpired());
    });
  }

  Future<void> setRetention(int days) async {
    if (days < 0 || days > 3650) return;
    _retention = days;
    notifyListeners();
    await LocalStore.writeSetting('plusTodoRetention', days);
    if (!_disposed) await cleanExpired();
  }

  Future<void> cleanExpired() async {
    if (_retention <= 0 || _disposed) return;
    final cutoff = DateTime.now().subtract(Duration(days: _retention));
    await clearCompleted(ids: {
      for (final todo in _todos)
        if (todo.done && todo.doneAt != null && !todo.doneAt!.isAfter(cutoff)) todo.id,
    });
  }

  Future<void> clearCompleted({Set<String>? ids}) async {
    final done = _todos.where((t) => t.done && !isDeletionProtected(t) && (ids == null || ids.contains(t.id))).toList();
    if (done.isEmpty) return;
    final photos = [
      for (final todo in done) ...[
        ...todo.photos,
        if (todo.cover.isNotEmpty) todo.cover,
      ],
    ];
    final removed = done.map((t) => t.id).toSet();
    _todos.removeWhere((t) => removed.contains(t.id));
    final kept = {for (final t in _todos) ...[t.cover, ...t.photos]};
    photos.removeWhere(kept.contains);
    notifyListeners();
    TodosWidgetService.syncSoon(_todos);
    await LocalStore.removeTodos(done.map((t) => t.id));
    await CoverStorage.forgetAll(photos);
  }
}

class _Tally {
  _Tally.of(List<Todo> todos) {
    for (final (index, todo) in todos.indexed) {
      at[todo.id] = index;
      if (todo.due case final due?) {
        (days[due.epochDay] ??= []).add(todo);
      }
      if (todo.done) {
        done++;
        continue;
      }
      pending++;
      _bump(projects, todo.project);
      for (final scope in [null, todo.project]) {
        if (todo.tags.isEmpty) _bump(untagged, scope);
        for (final tag in todo.tags) {
          _bump(tagged, (scope, tag));
        }
      }
    }
  }

  final at = <String, int>{};
  final days = <int, List<Todo>>{};
  final projects = <String, int>{};
  final untagged = <String?, int>{};
  final tagged = <(String?, String), int>{};
  int pending = 0;
  int done = 0;

  static void _bump<K>(Map<K, int> counts, K key) =>
      counts[key] = (counts[key] ?? 0) + 1;
}
