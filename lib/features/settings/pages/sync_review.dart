import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/features/todos/data/todo.dart';
import 'package:streak/services/backup_service.dart';
import 'package:streak/services/folder_sync.dart';
import '../settings_actions.dart';

class SyncReview extends StatefulWidget {
  const SyncReview({super.key});
  @override
  State<SyncReview> createState() => _SyncReviewState();
}

class _SyncReviewState extends State<SyncReview> {
  bool busy = false;
  String message = '';
  Future<void> run(Future<String> Function() work) async {
    if (busy) return;
    setState(() => busy = true);
    try {
      message = await work();
    } catch (e) {
      message = 'Falha ao acessar a pasta. Verifique as permissões.';
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<String> apply(String id, String raw, int choice) async {
    final conflict = jsonDecode(raw) as Map;
    final theirs = Todo.fromMap(Map<String, dynamic>.from(conflict['todo']));
    await BackupService.safetyCopy(requiredCopy: true);
    final pending = LocalStore.settingMap('todoReview');
    if (pending[id] != raw) return 'O registro mudou. Revise novamente.';
    final mine = LocalStore.todo(id);
    if (mine != null) {
      if (choice == 2) {
        final map = theirs.toMap()..['id'] = const Uuid().v4();
        await LocalStore.writeTodo(Todo.fromMap(map));
      }
      await LocalStore.writeTodo(choice == 1 ? theirs : mine);
    }
    pending.remove(id);
    await LocalStore.writeSetting('todoReview', pending);
    if (mounted) await SettingsActions.reloadAll(context);
    return 'Revisão concluída';
  }

  String label(Todo t) => [
    t.title,
    if (t.date.isNotEmpty) t.date,
    if (t.time != null) t.time!.format(context),
    if (t.done) 'Concluída',
  ].join(' · ');
  @override
  Widget build(BuildContext context) {
    final folder = LocalStore.setting('autoBackupFolder', '');
    final pending = LocalStore.settingMap('todoReview');
    return Scaffold(
      appBar: AppBar(title: const Text('Sincronização')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          const Text(
            'Configure o Syncthing nos dois dispositivos para compartilhar a pasta de backup.',
          ),
          ListTile(
            leading: const Icon(Icons.folder_outlined),
            title: Text(folder),
            subtitle: Text(LocalStore.setting('lastManualExport', '')),
          ),
          SwitchListTile(
            title: const Text('Revisar alterações em tarefas'),
            subtitle: const Text(
              'Pedir uma decisão antes de substituir uma tarefa local diferente.',
            ),
            value: LocalStore.setting('reviewSync', false),
            onChanged: busy
                ? null
                : (v) => run(() async {
                    await LocalStore.writeSetting('reviewSync', v);
                    return '';
                  }),
          ),
          FilledButton(
            onPressed: busy
                ? null
                : () => run(() async {
                    final path = await BackupService.runAuto(
                      folder: folder,
                      readable: false,
                    );
                    if (path == null)
                      return 'Nada exportado. Verifique a pasta e os dados.';
                    await LocalStore.writeSetting(
                      'lastManualExport',
                      'Última exportação: ${DateTime.now().toString().substring(0, 16)}',
                    );
                    return 'Exportado';
                  }),
            child: const Text('Exportar agora'),
          ),
          OutlinedButton(
            onPressed: busy
                ? null
                : () => run(() async {
                    await BackupService.safetyCopy(requiredCopy: true);
                    final count = await LocalStore.guardWrites(FolderSync.pull);
                    if (mounted) await SettingsActions.reloadAll(this.context);
                    return '$count alterações importadas';
                  }),
            child: const Text('Importar e revisar'),
          ),
          if (busy) const LinearProgressIndicator(),
          Text(message),
          for (final entry in pending.entries)
            Builder(
              builder: (c) {
                final mine = LocalStore.todo(entry.key);
                final row = jsonDecode(entry.value);
                final theirs = Todo.fromMap(
                  Map<String, dynamic>.from(row['todo']),
                );
                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Neste dispositivo: ${mine == null ? "Removida" : label(mine)}',
                        ),
                        Text('Recebida: ${label(theirs)}'),
                        Wrap(
                          children: [
                            for (final (i, name) in [
                              'Manter local',
                              'Usar recebida',
                              'Manter ambas',
                            ].indexed)
                              if (i == 0 ||
                                  mine != null &&
                                      (i == 1 ||
                                          (!theirs.repeats &&
                                              theirs.seriesId == null)))
                                TextButton(
                                  onPressed: busy
                                      ? null
                                      : () => run(
                                          () =>
                                              apply(entry.key, entry.value, i),
                                        ),
                                  child: Text(name),
                                ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
        ],
      ),
    );
  }
}
