import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:streak/core/database/local_store.dart';
import 'package:streak/core/utils/cover_storage.dart';

class ImageCleanupService {
  const ImageCleanupService._();

  static Set<String> inUse() {
    final used = <String>{};
    // Retired modules remain recoverable from a backup; do not sweep covers.
    void preserve(Object? value) {
      if (value is List) {
        for (final entry in value) { preserve(entry); }
      } else if (value is Map) {
        for (final entry in value.entries) {
          if (const {'cover', 'banner', 'background', 'image'}.contains(entry.key)
              && entry.value is String) used.add(entry.value as String);
          preserve(entry.value);
        }
      } else if (value is String) {
        used.add(value);
        if (value.startsWith('{') || value.startsWith('[')) {
          try { preserve(jsonDecode(value)); } catch (_) {}
        }
      }
    }
    for (final key in ['plusDates', 'plusCollectionsV1', 'plusCollectionTemplatesV1']) {
      preserve(LocalStore.setting<List>(key, const []));
    }
    for (final habit in LocalStore.readHabits().values) {
      used.add(habit.coverPath);
      used.add(habit.bookCoverPath);
    }
    for (final note in LocalStore.readNotes()) {
      used.addAll(note.photos);
    }
    for (final todo in LocalStore.readTodos()) {
      used.addAll(todo.photos);
      if (todo.cover.isNotEmpty) used.add(todo.cover);
    }
    used.addAll(
      List<String>.from(LocalStore.setting('focusImages', const <String>[])),
    );
    used.add(LocalStore.setting('focusImage', ''));
    used.remove('');
    return used;
  }

  static Future<void> run() async {
    try {
      final freed = await CoverStorage.sweep(inUse());
      if (freed > 0) debugPrint('Freed $freed bytes of unused images');
      await CoverStorage.clearPickerCache();
    } catch (e) {
      debugPrint('Image cleanup skipped: $e');
    }
  }
}
