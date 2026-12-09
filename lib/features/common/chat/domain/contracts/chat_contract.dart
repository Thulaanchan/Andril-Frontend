import '../module_config.dart';

enum ChatIssue {
  unavailable,
  denied,
  sessionExpired,
  invalidRequest,
  conflict,
  malformedResponse,
  stale,
  uncertain,
  unsupported
}

enum ChatSource { preview, developmentContract, unavailableProduction }

class ChatResult<T> {
  final T? value;
  final ChatIssue? issue;
  const ChatResult.success(T this.value) : issue = null;
  const ChatResult.failure(ChatIssue this.issue) : value = null;
  bool get isSuccess => issue == null;
  @override
  String toString() => 'ChatResult(${issue?.name ?? 'success'})';
}

String canonicalChatId(String value) {
  if (!RegExp(r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$')
          .hasMatch(value) ||
      value.replaceAll('-', '').replaceAll('0', '').isEmpty) {
    throw const FormatException('Invalid chat identifier.');
  }
  return value.toLowerCase();
}

/// Local binding metadata only. Never serialize subject/profile as authority.
/// A future server transport must independently resolve the authenticated actor.
class ChatRequestScope {
  final String subject;
  final AndrilModuleType module;
  final String profileId;
  final String conversationId;
  ChatRequestScope(
      {required this.subject,
      required this.module,
      required String profileId,
      required String conversationId})
      : profileId = canonicalChatId(profileId),
        conversationId = canonicalChatId(conversationId) {
    if (subject.trim().isEmpty)
      throw const FormatException('Missing chat scope.');
  }
  @override
  bool operator ==(Object other) =>
      other is ChatRequestScope &&
      other.subject == subject &&
      other.module == module &&
      other.profileId == profileId &&
      other.conversationId == conversationId;
  @override
  int get hashCode => Object.hash(subject, module, profileId, conversationId);
  @override
  String toString() => 'ChatRequestScope(private)';
}

/// D10 redacted projection. Sender identity and delivery/read receipts are NOT
/// present in this contract. Server timestamp precision is retained verbatim.
class CanonicalChatMessage {
  final String messageId;
  final String conversationId;
  final AndrilModuleType module;
  final String text;
  final String serverTimestamp;
  final DateTime createdAtUtc;
  CanonicalChatMessage(
      {required String messageId,
      required String conversationId,
      required this.module,
      required this.text,
      required this.serverTimestamp})
      : messageId = canonicalChatId(messageId),
        conversationId = canonicalChatId(conversationId),
        createdAtUtc = _timestamp(serverTimestamp) {
    if (text.trim().isEmpty)
      throw const FormatException('Invalid chat content.');
  }
  static DateTime _timestamp(String value) {
    final pattern = RegExp(
        r'^(\d{4})-(\d{2})-(\d{2})T(\d{2}):(\d{2}):(\d{2})(?:\.(\d{1,7}))?(?:Z|\+00:00)$');
    final match = pattern.firstMatch(value);
    final parsed = DateTime.tryParse(value);
    if (match == null || parsed == null)
      throw const FormatException('Invalid server time.');
    final parts = [for (var n = 1; n <= 6; n++) int.parse(match.group(n)!)];
    final date = DateTime.utc(parts[0], parts[1], parts[2]);
    if (parts[0] == 0 ||
        date.year != parts[0] ||
        date.month != parts[1] ||
        date.day != parts[2] ||
        parts[3] > 23 ||
        parts[4] > 59 ||
        parts[5] > 59) {
      throw const FormatException('Invalid server time.');
    }
    return parsed.toUtc();
  }

  bool sameContent(CanonicalChatMessage other) =>
      messageId == other.messageId &&
      conversationId == other.conversationId &&
      module == other.module &&
      text == other.text &&
      createdAtUtc == other.createdAtUtc &&
      _precision(serverTimestamp) == _precision(other.serverTimestamp);
  // DateTime truncates .NET's seventh fractional digit; compare it separately.
  static String _precision(String value) =>
      (RegExp(r'\.(\d+)').firstMatch(value)?.group(1) ?? '').padRight(7, '0');
  @override
  String toString() => 'CanonicalChatMessage(private)';
}

class ChatHistoryPage {
  final List<CanonicalChatMessage> items;
  final String? nextCursor;
  ChatHistoryPage(Iterable<CanonicalChatMessage> items, this.nextCursor)
      : items = List.unmodifiable(items);
  @override
  String toString() => 'ChatHistoryPage(private)';
}

/// D9 internal request identity. Reuse only with EXACT content and same scope.
/// This is not a published HTTP request DTO or a production idempotency promise.
class ChatSubmission {
  final String requestId;
  final String text;
  ChatSubmission({required String requestId, required this.text})
      : requestId = canonicalChatId(requestId) {
    if (text.trim().isEmpty)
      throw const FormatException('Invalid chat content.');
  }
  @override
  String toString() => 'ChatSubmission(private)';
}

enum ChatPublication { notAttempted, attempted, uncertain }

class ConfirmedChatSubmission {
  final CanonicalChatMessage message;
  final ChatPublication publication;
  const ConfirmedChatSubmission(this.message, this.publication);
  // Canonical storage success is not a delivery receipt, regardless of publication.
  @override
  String toString() => 'ConfirmedChatSubmission(private)';
}
