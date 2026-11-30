import '../../domain/contracts/chat_contract.dart';
import '../../domain/module_config.dart';

/// Candidate D10 SignalR JSON projection ONLY; no production DTO is ratified.
class DevelopmentChatDto {
  static ChatIssue? status(Object? value) {
    if (value is! int) throw const FormatException('Unsupported chat status.');
    return switch (value) {
      0 => ChatIssue.unavailable,
      1 => null,
      2 => ChatIssue.denied,
      3 => ChatIssue.invalidRequest,
      4 => ChatIssue.conflict,
      _ => throw const FormatException('Unsupported chat status.'),
    };
  }

  static CanonicalChatMessage message(
      Map<String, Object?> json, ChatRequestScope scope) {
    if (json['module'] is! int)
      throw const FormatException('Unsupported chat module.');
    final module = switch (json['module']) {
      1 => AndrilModuleType.learning,
      2 => AndrilModuleType.hobbies,
      3 => AndrilModuleType.social,
      _ => throw const FormatException('Unsupported chat module.'),
    };
    // ChatMoodTonePolicy currently rejects every non-null value, including Social.
    if (module != scope.module ||
        json['moodTone'] != null ||
        json['messageId'] is! String ||
        json['conversationId'] is! String ||
        json['text'] is! String ||
        json['createdAtUtc'] is! String) {
      throw const FormatException('Invalid scoped message.');
    }
    final value = CanonicalChatMessage(
        messageId: json['messageId'] as String,
        conversationId: json['conversationId'] as String,
        module: module,
        text: json['text'] as String,
        serverTimestamp: json['createdAtUtc'] as String);
    if (value.conversationId != scope.conversationId) {
      throw const FormatException('Foreign conversation.');
    }
    // Sender/account/profile fields are deliberately not mapped or exposed.
    return value;
  }

  static ChatResult<ChatHistoryPage> history(
      Map<String, Object?> json, ChatRequestScope scope, int pageSize) {
    final issue = status(json['status']);
    if (issue != null) return ChatResult.failure(issue);
    final value = json['value'];
    if (value is! Map<String, Object?> ||
        value['items'] is! List ||
        (value['nextCursor'] != null && value['nextCursor'] is! String) ||
        value['nextCursor'] == '')
      throw const FormatException('Invalid history.');
    final items = <CanonicalChatMessage>[];
    final seen = <String, CanonicalChatMessage>{};
    for (final raw in value['items'] as List) {
      if (raw is! Map<String, Object?>)
        throw const FormatException('Invalid message.');
      final item = message(raw, scope);
      if (seen[item.messageId] case final prior?) {
        if (!prior.sameContent(item))
          throw const FormatException('Conflicting message.');
      } else {
        seen[item.messageId] = item;
        items.add(item);
      }
    }
    if ((value['items'] as List).length > pageSize)
      throw const FormatException('Invalid page.');
    return ChatResult.success(
        ChatHistoryPage(items, value['nextCursor'] as String?));
  }
}
