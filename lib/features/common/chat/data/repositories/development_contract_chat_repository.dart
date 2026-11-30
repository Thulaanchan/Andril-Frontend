import '../../domain/contracts/chat_contract.dart';
import '../../domain/repositories/chat_repository.dart';
import '../contracts/development_chat_dto.dart';
import '../contracts/development_chat_transport.dart';

/// Contract preparation, not a live adapter. Ownership of this volatile instance
/// belongs to one ViewModel binding. No automatic retries or content logging.
class DevelopmentContractChatRepository implements ChatRepository {
  @override
  final ChatRequestScope scope;
  final DevelopmentChatTransport transport;
  final bool Function() isCurrent;
  final Map<String, String> _requests = {};
  bool _closed = false;
  DevelopmentContractChatRepository(
      {required this.scope, required this.transport, required this.isCurrent});
  @override
  ChatSource get source => transport is UnavailableProductionChatTransport
      ? ChatSource.unavailableProduction
      : ChatSource.developmentContract;
  bool get _active {
    try {
      return !_closed && isCurrent();
    } catch (_) {
      return false;
    }
  }

  Future<ChatResult<T>> _run<T>(Future<ChatResult<T>> Function() operation,
      {bool mutation = false}) async {
    if (!_active) return const ChatResult.failure(ChatIssue.stale);
    try {
      final result = await operation();
      return _active ? result : const ChatResult.failure(ChatIssue.stale);
    } on DevelopmentChatFailure catch (e) {
      return ChatResult.failure(_active ? e.issue : ChatIssue.stale);
    } on FormatException {
      return ChatResult.failure(
          _active ? ChatIssue.malformedResponse : ChatIssue.stale);
    } catch (_) {
      return ChatResult.failure(!_active
          ? ChatIssue.stale
          : mutation
              ? ChatIssue.uncertain
              : ChatIssue.unavailable);
    }
  }

  @override
  Future<ChatResult<bool>> open() => _run(() async {
        final result = await transport.open(scope);
        if (result.isSuccess && result.value != true) {
          return const ChatResult.failure(ChatIssue.malformedResponse);
        }
        return result;
      });
  @override
  Future<ChatResult<ChatHistoryPage>> history(
          {required int pageSize, String? cursor}) =>
      _run(() async {
        if (pageSize <= 0 || cursor == '')
          return const ChatResult.failure(ChatIssue.invalidRequest);
        return DevelopmentChatDto.history(
            await transport.readHistory(scope, pageSize, cursor),
            scope,
            pageSize);
      });
  @override
  Future<ChatResult<ConfirmedChatSubmission>> submit(
          ChatSubmission submission) =>
      _run(() async {
        final previous = _requests[submission.requestId];
        if (previous != null && previous != submission.text)
          return const ChatResult.failure(ChatIssue.conflict);
        _requests[submission.requestId] = submission.text;
        final result = await transport.sendText(scope, submission);
        if (result.isSuccess) {
          final message = result.value?.message;
          if (message == null ||
              message.module != scope.module ||
              message.conversationId != scope.conversationId ||
              message.text != submission.text) {
            return const ChatResult.failure(ChatIssue.malformedResponse);
          }
        }
        return result;
      }, mutation: true);
  @override
  Future<ChatResult<String?>> acknowledgeReconciled(String messageId) =>
      _run(() async {
        final id = canonicalChatId(messageId);
        final result = await transport.acknowledge(scope, id);
        if (result.isSuccess && result.value != id)
          return const ChatResult.failure(ChatIssue.malformedResponse);
        return result;
      });
  @override
  void dispose() {
    _closed = true;
    _requests.clear();
  }
}
