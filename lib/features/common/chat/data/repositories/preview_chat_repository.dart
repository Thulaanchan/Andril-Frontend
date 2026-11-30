import '../../domain/contracts/chat_contract.dart';
import '../../domain/repositories/chat_repository.dart';

/// Explicit immutable sample history. Never substituted by production factories.
/// Does not fabricate server submission, pagination or acknowledgement results.
class PreviewChatRepository implements ChatRepository {
  @override
  final ChatRequestScope scope;
  List<CanonicalChatMessage> _samples;
  bool _closed = false;
  PreviewChatRepository(
      {required this.scope, required Iterable<CanonicalChatMessage> samples})
      : _samples = List.unmodifiable(samples) {
    if (_samples.any((x) =>
        x.module != scope.module || x.conversationId != scope.conversationId)) {
      throw const FormatException('Foreign preview sample.');
    }
  }
  @override
  ChatSource get source => ChatSource.preview;
  @override
  Future<ChatResult<bool>> open() async => _closed
      ? const ChatResult.failure(ChatIssue.stale)
      : const ChatResult.success(true);
  @override
  Future<ChatResult<ChatHistoryPage>> history(
      {required int pageSize, String? cursor}) async {
    if (_closed) return const ChatResult.failure(ChatIssue.stale);
    if (pageSize <= 0)
      return const ChatResult.failure(ChatIssue.invalidRequest);
    if (cursor != null || _samples.length > pageSize)
      return const ChatResult.failure(ChatIssue.unsupported);
    return ChatResult.success(ChatHistoryPage(_samples, null));
  }

  @override
  Future<ChatResult<ConfirmedChatSubmission>> submit(
          ChatSubmission submission) async =>
      ChatResult.failure(_closed ? ChatIssue.stale : ChatIssue.unsupported);
  @override
  Future<ChatResult<String?>> acknowledgeReconciled(String messageId) async =>
      ChatResult.failure(_closed ? ChatIssue.stale : ChatIssue.unsupported);
  @override
  void dispose() {
    _closed = true;
    _samples = const [];
  }
}
