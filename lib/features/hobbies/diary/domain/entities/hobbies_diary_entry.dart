import 'package:flutter/foundation.dart';

/// Module-private Hobbies Diary Entry (`CF-13`, `H37-H42`).
///
/// Strictly private to the signed-in user within the `'hobbies'` module, with
/// single-entry-per-date cardinality (`YYYY-MM-DD`).
@immutable
class HobbiesDiaryEntry {
  const HobbiesDiaryEntry({
    required this.id,
    required this.dateKey,
    required this.title,
    required this.content,
    required this.updatedAt,
    this.tags = const <String>[],
    this.moduleScope = 'hobbies',
  });

  final String id;

  /// Canonical calendar date key `YYYY-MM-DD`.
  final String dateKey;
  final String title;
  final String content;
  final DateTime updatedAt;
  final List<String> tags;
  final String moduleScope;

  static String formatDateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  HobbiesDiaryEntry copyWith({
    String? id,
    String? dateKey,
    String? title,
    String? content,
    DateTime? updatedAt,
    List<String>? tags,
    String? moduleScope,
  }) {
    return HobbiesDiaryEntry(
      id: id ?? this.id,
      dateKey: dateKey ?? this.dateKey,
      title: title ?? this.title,
      content: content ?? this.content,
      updatedAt: updatedAt ?? this.updatedAt,
      tags: tags ?? this.tags,
      moduleScope: moduleScope ?? this.moduleScope,
    );
  }
}

/// Validates Hobbies Diary invariants (module privacy & 1 entry per dateKey).
abstract final class HobbiesDiaryPolicy {
  static const int maxContentLength = 2000;

  static const String unavailableNotice =
      'Hobbies private diary storage requires backend endpoint activation (/api/v1/hobbies/diary). Existing local edits are not synced to server until enabled.';

  static Map<String, HobbiesDiaryEntry> indexByDate(
    List<HobbiesDiaryEntry> entries,
  ) {
    final map = <String, HobbiesDiaryEntry>{};
    for (final entry in entries) {
      if (entry.moduleScope != 'hobbies') {
        throw StateError('Cross-module diary entry rejected.');
      }
      if (map.containsKey(entry.dateKey)) {
        throw StateError(
          'Single-entry-per-date cardinality violated for ${entry.dateKey}.',
        );
      }
      map[entry.dateKey] = entry;
    }
    return map;
  }
}
