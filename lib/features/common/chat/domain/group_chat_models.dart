import 'package:flutter/foundation.dart';

import 'module_config.dart';

enum GroupChatSurfaceState {
  loading,
  empty,
  unavailable,
  accessDenied,
  error,
  content,
}

enum AndrilGroupKind { classroom, club, zone }

/// UI scope pairing; it deliberately does not grant membership or communication rights.
@immutable
class GroupChatScope {
  const GroupChatScope._(this.moduleType, this.groupKind, this.label);

  final AndrilModuleType moduleType;
  final AndrilGroupKind groupKind;
  final String label;

  static GroupChatScope forModule(AndrilModuleType module) => switch (module) {
        AndrilModuleType.learning => const GroupChatScope._(
            AndrilModuleType.learning,
            AndrilGroupKind.classroom,
            'Classroom',
          ),
        AndrilModuleType.hobbies => const GroupChatScope._(
            AndrilModuleType.hobbies,
            AndrilGroupKind.club,
            'Club',
          ),
        AndrilModuleType.social => const GroupChatScope._(
            AndrilModuleType.social,
            AndrilGroupKind.zone,
            'Zone',
          ),
      };

  bool accepts(AndrilModuleType module, AndrilGroupKind kind) =>
      moduleType == module && groupKind == kind;
}

@immutable
class GroupChatParticipantPreview {
  const GroupChatParticipantPreview({
    required this.groupId,
    required this.moduleType,
    required this.displayName,
    this.avatarAsset,
  });

  final String groupId;
  final AndrilModuleType moduleType;
  final String displayName;
  final String? avatarAsset;
}

@immutable
class GroupChatMessagePreview {
  const GroupChatMessagePreview({
    required this.id,
    required this.groupId,
    required this.moduleType,
    required this.senderName,
    required this.text,
    required this.createdAt,
    this.isOwnMessage = false,
    this.attachmentLabel,
    this.moodTone,
  });

  final String id;
  final String groupId;
  final AndrilModuleType moduleType;
  final String senderName;
  final String text;
  final DateTime createdAt;
  final bool isOwnMessage;
  final String? attachmentLabel;
  final String? moodTone;
}

@immutable
class GroupChatPreview {
  const GroupChatPreview({
    required this.id,
    required this.moduleType,
    required this.groupKind,
    required this.name,
    this.imageAsset,
    this.participantCount = 0,
    this.participants = const [],
    this.messages = const [],
    this.unreadCount = 0,
  });

  final String id;
  final AndrilModuleType moduleType;
  final AndrilGroupKind groupKind;
  final String name;
  final String? imageAsset;
  final int participantCount;
  final List<GroupChatParticipantPreview> participants;
  final List<GroupChatMessagePreview> messages;
  final int unreadCount;

  bool belongsTo(GroupChatScope scope) =>
      scope.accepts(moduleType, groupKind) &&
      participants.every(
        (person) => person.moduleType == moduleType && person.groupId == id,
      ) &&
      messages.every(
        (message) =>
            message.moduleType == moduleType &&
            message.groupId == id &&
            (message.moodTone == null || moduleType == AndrilModuleType.social),
      );
}
