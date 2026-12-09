import 'package:flutter/foundation.dart';

import '../../../../core/security/session/session_controller.dart';

enum NotificationModule {
  learning('learning'),
  hobbies('hobbies'),
  social('social');

  const NotificationModule(this.wireValue);
  final String wireValue;
}

/// Local cache/request scope. Profile identity is never sent as authority.
@immutable
class NotificationRequestContext {
  NotificationRequestContext({
    required this.module,
    required this.moduleProfileId,
    required this.session,
  }) {
    if (moduleProfileId.trim().isEmpty) {
      throw ArgumentError.value(moduleProfileId, 'moduleProfileId');
    }
  }

  final NotificationModule module;
  final String moduleProfileId;
  final BackendSession session;

  @override
  bool operator ==(Object other) =>
      other is NotificationRequestContext &&
      other.module == module &&
      other.moduleProfileId == moduleProfileId &&
      other.session == session;

  @override
  int get hashCode => Object.hash(module, moduleProfileId, session);

  @override
  String toString() =>
      'NotificationRequestContext(${module.wireValue}, private scope redacted)';
}
