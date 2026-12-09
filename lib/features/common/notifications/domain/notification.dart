import 'package:flutter/foundation.dart';

@immutable
class Notification {
  const Notification({
    required this.id,
    required this.type,
    required this.title,
    required this.preview,
    required this.createdAtUtc,
    required this.readAtUtc,
  });

  final String id;
  final String type;
  final String title;
  final String? preview;
  final DateTime createdAtUtc;
  final DateTime? readAtUtc;

  bool get isRead => readAtUtc != null;

  @override
  bool operator ==(Object other) =>
      other is Notification &&
      other.id == id &&
      other.type == type &&
      other.title == title &&
      other.preview == preview &&
      other.createdAtUtc == createdAtUtc &&
      other.readAtUtc == readAtUtc;

  @override
  int get hashCode =>
      Object.hash(id, type, title, preview, createdAtUtc, readAtUtc);

  @override
  String toString() => 'Notification($id, private content redacted)';
}
