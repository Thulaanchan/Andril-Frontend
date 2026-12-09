import '../contracts/chat_contract.dart';

abstract interface class ChatRepository {
  ChatRequestScope get scope;
  ChatSource get source;
  Future<ChatResult<bool>> open();
  Future<ChatResult<ChatHistoryPage>> history(
      {required int pageSize, String? cursor});
  Future<ChatResult<ConfirmedChatSubmission>> submit(ChatSubmission submission);
  Future<ChatResult<String?>> acknowledgeReconciled(String messageId);
  void dispose();
}
