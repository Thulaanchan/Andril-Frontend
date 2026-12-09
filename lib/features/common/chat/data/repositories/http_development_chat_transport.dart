import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import 'package:andril_mobile/core/security/session/session_controller.dart';
import 'package:flutter/foundation.dart';

import '../../domain/contracts/chat_contract.dart';
import '../../domain/module_config.dart';
import '../contracts/development_chat_transport.dart';

/// HTTP transport for [DevelopmentContractChatRepository] backed by
/// `/api/v1/communication/chat/*` via [AndrilApiClient].
///
/// Preserves strict module isolation, post-await session revalidation,
/// null MoodTone (fail-closed), and sanitized error mapping.
class HttpDevelopmentChatTransport extends DevelopmentChatTransport {
  HttpDevelopmentChatTransport({
    required AndrilApiClient api,
    required SessionController session,
    required VoidCallback authorizeAccess,
    this.groupId,
  })  : _api = api,
        _session = session,
        _authorizeAccess = authorizeAccess;

  final AndrilApiClient _api;
  final SessionController _session;
  final VoidCallback _authorizeAccess;
  final String? groupId;

  NotificationModuleWireValue _wireModule(AndrilModuleType module) =>
      switch (module) {
        AndrilModuleType.learning => NotificationModuleWireValue.learning,
        AndrilModuleType.hobbies => NotificationModuleWireValue.hobbies,
        AndrilModuleType.social => NotificationModuleWireValue.social,
      };

  int _wireModuleInt(AndrilModuleType module) => switch (module) {
        AndrilModuleType.learning => 1,
        AndrilModuleType.hobbies => 2,
        AndrilModuleType.social => 3,
      };

  BackendSession? _activeSession(ChatRequestScope scope) {
    final owner = _session.backendSession;
    final wire = _wireModule(scope.module).value;
    if (owner == null ||
        _session.phase != SessionPhase.signedIn ||
        _session.activeModule != wire ||
        !_session.isModuleHomeAuthorized(wire)) {
      return null;
    }
    return owner;
  }

  ChatIssue _mapFailure(HandoffFailure error) => switch (error.issue) {
        HandoffIssue.reauthenticationRequired ||
        HandoffIssue.verificationRequired ||
        HandoffIssue.forbidden ||
        HandoffIssue.sessionChanged =>
          ChatIssue.denied,
        HandoffIssue.badRequest => ChatIssue.invalidRequest,
        HandoffIssue.conflict => ChatIssue.conflict,
        HandoffIssue.invalidResponse => ChatIssue.malformedResponse,
        _ => ChatIssue.unavailable,
      };

  @override
  Future<ChatResult<bool>> open(ChatRequestScope scope) async {
    final owner = _activeSession(scope);
    if (owner == null) return const ChatResult.failure(ChatIssue.denied);
    final gid = groupId;
    if (gid == null || gid.trim().isEmpty) {
      return const ChatResult.success(true);
    }
    try {
      await _api.createOrSyncGroupChatConversation(
        owner,
        module: _wireModule(scope.module),
        conversationId: scope.conversationId,
        groupId: gid,
        authorizeAccess: _authorizeAccess,
      );
      return const ChatResult.success(true);
    } on HandoffFailure catch (e) {
      return ChatResult.failure(_mapFailure(e));
    }
  }

  @override
  Future<Map<String, Object?>> readHistory(
    ChatRequestScope scope,
    int pageSize,
    String? cursor,
  ) async {
    final owner = _activeSession(scope);
    if (owner == null) throw const DevelopmentChatFailure(ChatIssue.denied);
    DateTime? beforeUtc;
    if (cursor != null) {
      beforeUtc = DateTime.tryParse(cursor)?.toUtc();
      if (beforeUtc == null) {
        throw const DevelopmentChatFailure(ChatIssue.invalidRequest);
      }
    }
    try {
      final rows = await _api.readChatMessages(
        owner,
        module: _wireModule(scope.module),
        conversationId: scope.conversationId,
        beforeUtc: beforeUtc,
        limit: pageSize,
        authorizeAccess: _authorizeAccess,
      );
      final modInt = _wireModuleInt(scope.module);
      final items = rows
          .whereType<Map>()
          .map((m) => <String, Object?>{
                'module': modInt,
                'moodTone': null,
                'messageId': m['messageId'],
                'conversationId': m['conversationId'],
                'text': m['text'],
                'createdAtUtc': m['createdAtUtc'],
              })
          .toList();
      final nextCursor = items.length == pageSize
          ? items.last['createdAtUtc'] as String?
          : null;
      return {
        'status': 1,
        'value': {
          'items': items,
          'nextCursor': nextCursor,
        },
      };
    } on HandoffFailure catch (e) {
      throw DevelopmentChatFailure(_mapFailure(e));
    }
  }

  @override
  Future<ChatResult<ConfirmedChatSubmission>> sendText(
    ChatRequestScope scope,
    ChatSubmission submission,
  ) async {
    final owner = _activeSession(scope);
    if (owner == null) return const ChatResult.failure(ChatIssue.denied);
    try {
      final raw = await _api.sendChatTextMessage(
        owner,
        module: _wireModule(scope.module),
        conversationId: scope.conversationId,
        messageId: submission.requestId,
        text: submission.text,
        authorizeAccess: _authorizeAccess,
      );
      return ChatResult.success(
        ConfirmedChatSubmission(
          CanonicalChatMessage(
            messageId: raw['messageId'] as String,
            conversationId: raw['conversationId'] as String,
            module: scope.module,
            text: raw['text'] as String,
            serverTimestamp: raw['createdAtUtc'] as String,
          ),
          ChatPublication.notAttempted,
        ),
      );
    } on HandoffFailure catch (e) {
      return ChatResult.failure(_mapFailure(e));
    }
  }

  @override
  Future<ChatResult<String?>> acknowledge(
    ChatRequestScope scope,
    String messageId,
  ) async {
    final owner = _activeSession(scope);
    if (owner == null) return const ChatResult.failure(ChatIssue.denied);
    try {
      await _api.recordChatMessageReceipt(
        owner,
        module: _wireModule(scope.module),
        conversationId: scope.conversationId,
        messageId: messageId,
        read: true,
        authorizeAccess: _authorizeAccess,
      );
      return ChatResult.success(messageId);
    } on HandoffFailure catch (e) {
      return ChatResult.failure(_mapFailure(e));
    }
  }
}
