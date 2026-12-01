import '../../domain/contracts/chat_contract.dart';

/// Local preparation port for internal D8/D9 and D10 read/ack operations.
/// NOT a hub implementation. In particular, D10 has no SendMessage hub method.
/// The D9 send result below is a typed projection, not an invented wire DTO.
abstract class DevelopmentChatTransport {
  Future<ChatResult<bool>> open(ChatRequestScope scope);
  Future<Map<String, Object?>> readHistory(
      ChatRequestScope scope, int pageSize, String? cursor);
  Future<ChatResult<ConfirmedChatSubmission>> sendText(
      ChatRequestScope scope, ChatSubmission submission);
  Future<ChatResult<String?>> acknowledge(
          ChatRequestScope scope, String messageId) async =>
      const ChatResult.failure(ChatIssue.unsupported);
}

/// No URLs, credentials, network calls, provider registration, or mock fallback.
class UnavailableProductionChatTransport extends DevelopmentChatTransport {
  @override
  Future<ChatResult<String?>> acknowledge(
          ChatRequestScope scope, String messageId) async =>
      const ChatResult.failure(ChatIssue.unavailable);
  @override
  Future<ChatResult<bool>> open(ChatRequestScope scope) async =>
      const ChatResult.failure(ChatIssue.unavailable);
  @override
  Future<Map<String, Object?>> readHistory(
          ChatRequestScope scope, int pageSize, String? cursor) async =>
      const {'status': 0};
  @override
  Future<ChatResult<ConfirmedChatSubmission>> sendText(
          ChatRequestScope scope, ChatSubmission submission) async =>
      const ChatResult.failure(ChatIssue.unavailable);
}

class DevelopmentChatFailure implements Exception {
  final ChatIssue issue;
  const DevelopmentChatFailure(this.issue);
  @override
  String toString() => 'DevelopmentChatFailure(${issue.name})';
}
