import '../../domain/notification.dart';

class NotificationDto {
  NotificationDto._(this.value);

  final Notification value;

  factory NotificationDto.fromJson(Object? json) {
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Invalid notification object.');
    }
    const keys = {
      'id',
      'type',
      'title',
      'preview',
      'createdAtUtc',
      'readAtUtc',
      'isRead',
    };
    if (json.length != keys.length || !keys.every(json.containsKey)) {
      throw const FormatException('Invalid notification fields.');
    }

    final id = json['id'];
    final type = json['type'];
    final title = json['title'];
    final preview = json['preview'];
    final createdAt = json['createdAtUtc'];
    final readAt = json['readAtUtc'];
    final isRead = json['isRead'];
    if (id is! String ||
        !_isUuid(id) ||
        type is! String ||
        title is! String ||
        (preview != null && preview is! String) ||
        createdAt is! String ||
        (readAt != null && readAt is! String) ||
        isRead is! bool) {
      throw const FormatException('Invalid notification values.');
    }

    final createdAtUtc = _parseOffsetDateTime(createdAt);
    final readAtUtc =
        readAt == null ? null : _parseOffsetDateTime(readAt as String);
    if (isRead != (readAtUtc != null)) {
      throw const FormatException('Notification read state is inconsistent.');
    }

    return NotificationDto._(Notification(
      id: id.toLowerCase(),
      type: type,
      title: title,
      preview: preview as String?,
      createdAtUtc: createdAtUtc,
      readAtUtc: readAtUtc,
    ));
  }

  Map<String, Object?> toJson() => {
        'id': value.id,
        'type': value.type,
        'title': value.title,
        'preview': value.preview,
        'createdAtUtc': value.createdAtUtc.toUtc().toIso8601String(),
        'readAtUtc': value.readAtUtc?.toUtc().toIso8601String(),
        'isRead': value.isRead,
      };

  static bool _isUuid(String value) =>
      RegExp(
        r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
      ).hasMatch(value) &&
      value.toLowerCase() != '00000000-0000-0000-0000-000000000000';

  static DateTime _parseOffsetDateTime(String value) {
    final match = RegExp(
      r'^(\d{4}-\d\d-\d\dT\d\d:\d\d:\d\d(?:\.\d+)?)(?:Z|[+-]\d\d:\d\d)$',
      caseSensitive: false,
    ).firstMatch(value);
    if (match == null) {
      throw const FormatException('Invalid notification timestamp.');
    }
    final local = DateTime.tryParse('${match.group(1)}Z');
    if (local == null ||
        local.toIso8601String().substring(0, 19) !=
            match.group(1)!.substring(0, 19)) {
      throw const FormatException('Invalid notification timestamp.');
    }
    final parsed = DateTime.tryParse(value);
    if (parsed == null) {
      throw const FormatException('Invalid notification timestamp.');
    }
    return parsed.toUtc();
  }
}
