import 'package:flutter/foundation.dart';
import '../../../../../core/security/session/session_controller.dart';
import '../../domain/contracts/chat_contract.dart';
import '../../domain/repositories/chat_repository.dart';
import '../lifecycle/module_chat_lifecycle.dart';

enum ChatViewState {
  initial,
  loading,
  loaded,
  empty,
  sending,
  recoverableError,
  accessDenied,
  sessionExpired,
  serviceUnavailable
}

enum LocalSubmissionState { pending, confirmed, failed, uncertain }

class LocalChatSubmission {
  final ChatSubmission submission;
  final LocalSubmissionState state;
  final String? canonicalMessageId;
  const LocalChatSubmission(this.submission, this.state,
      [this.canonicalMessageId]);
  @override
  String toString() => 'LocalChatSubmission(${state.name})';
}

/// New contract foundation only; no production screen or transport registration.
/// Canonical messages are indexed by ID. ONLY historyIds carries server order;
/// a submit response cannot invent sequence, delivery, sender or read receipts.
class ChatViewModel extends ChangeNotifier {
  ModuleChatLifecycle _lifecycle;
  ChatRepository _repository;
  ChatViewState _state = ChatViewState.initial;
  final Map<String, CanonicalChatMessage> _canonical = {};
  final List<String> _historyIds = [];
  final Map<String, LocalChatSubmission> _submissions = {};
  final Set<String> _usedCursors = {};
  String? _cursor;
  int? _pageSize;
  int _binding = 0;
  int _reading = 0;
  int _mutations = 0;
  bool _sending = false;
  bool _closed = false;
  bool _disposed = false;
  bool _needsReconciliation = false;
  late int _lifecycleGeneration;
  ChatIssue? _issue;
  ChatViewModel(
      {required ModuleChatLifecycle lifecycle,
      required ChatRepository repository})
      : _lifecycle = lifecycle,
        _repository = repository {
    _lifecycleGeneration = lifecycle.generation;
    _lifecycle.addListener(_onScopeChanged);
    if (!_scopeMatches) _deny();
  }
  ChatViewState get state => _state;
  ChatIssue? get issue => _issue;
  ChatSource get source => _repository.source;
  Map<String, CanonicalChatMessage> get canonicalMessages =>
      Map.unmodifiable(_canonical);
  List<CanonicalChatMessage> get history =>
      List.unmodifiable(_historyIds.map((id) => _canonical[id]!));
  Map<String, LocalChatSubmission> get submissions =>
      Map.unmodifiable(_submissions);
  String? get nextCursor => _cursor;
  bool get needsHistoryReconciliation => _needsReconciliation;
  bool get _scopeMatches =>
      _lifecycle.isCurrent(_lifecycleGeneration) &&
      _repository.scope.subject == _lifecycle.session.subject &&
      _repository.scope.module == _lifecycle.moduleType &&
      _repository.scope.profileId == _lifecycle.moduleProfileId.toLowerCase();
  bool get _active => !_disposed && !_closed && _scopeMatches;
  bool _current(int ticket) => _active && ticket == _binding;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  void _clear() {
    _binding++;
    _reading++;
    _canonical.clear();
    _historyIds.clear();
    _submissions.clear();
    _usedCursors.clear();
    _cursor = null;
    _pageSize = null;
    _sending = false;
    _needsReconciliation = false;
  }

  void _deny() {
    _clear();
    _closed = true;
    _state = _lifecycle.session.phase == SessionPhase.signedIn
        ? ChatViewState.accessDenied
        : ChatViewState.sessionExpired;
    _issue = _state == ChatViewState.sessionExpired
        ? ChatIssue.sessionExpired
        : ChatIssue.denied;
    _repository.dispose();
  }

  void _onScopeChanged() {
    if (!_scopeMatches) {
      _deny();
      _notify();
    }
  }

  bool _ready() {
    if (_active) return true;
    if (!_disposed && !_closed) {
      _deny();
      _notify();
    }
    return false;
  }

  void replaceBinding(
      {required ModuleChatLifecycle lifecycle,
      required ChatRepository repository}) {
    if (_disposed) {
      repository.dispose();
      return;
    }
    _lifecycle.removeListener(_onScopeChanged);
    if (!identical(_lifecycle, lifecycle)) _lifecycle.invalidate();
    _repository.dispose();
    _clear();
    _closed = false;
    _lifecycle = lifecycle;
    _repository = repository;
    _lifecycleGeneration = lifecycle.generation;
    _state = ChatViewState.initial;
    _issue = null;
    _lifecycle.addListener(_onScopeChanged);
    if (!_scopeMatches) _deny();
    _notify();
  }

  void _failure(ChatIssue issue) {
    _issue = issue;
    if (issue == ChatIssue.denied ||
        issue == ChatIssue.sessionExpired ||
        issue == ChatIssue.stale) {
      _clear();
      _closed = true;
      _repository.dispose();
      _state = issue == ChatIssue.sessionExpired
          ? ChatViewState.sessionExpired
          : ChatViewState.accessDenied;
    } else {
      if (issue == ChatIssue.unavailable ||
          issue == ChatIssue.unsupported ||
          issue == ChatIssue.malformedResponse) {
        _canonical.clear();
        _historyIds.clear();
        _cursor = null;
        _usedCursors.clear();
      }
      _state = issue == ChatIssue.unavailable || issue == ChatIssue.unsupported
          ? ChatViewState.serviceUnavailable
          : ChatViewState.recoverableError;
    }
  }

  Future<void> loadHistory({required int pageSize}) =>
      _load(pageSize, null, fresh: true);
  Future<void> loadMore() async {
    if (_cursor != null &&
        _pageSize != null &&
        _state != ChatViewState.loading) {
      await _load(_pageSize!, _cursor, fresh: false);
    }
  }

  Future<void> _load(int pageSize, String? cursor,
      {required bool fresh}) async {
    if (!_ready()) return;
    final ticket = _binding;
    final read = ++_reading;
    final mutations = _mutations;
    if (fresh) {
      _canonical.clear();
      _historyIds.clear();
      _cursor = null;
      _usedCursors.clear();
    }
    _state = ChatViewState.loading;
    _issue = null;
    _notify();
    final result =
        await _repository.history(pageSize: pageSize, cursor: cursor);
    if (!_current(ticket) || read != _reading) return;
    if (!result.isSuccess) {
      _failure(result.issue!);
      _notify();
      return;
    }
    final page = result.value!;
    final candidate = Map<String, CanonicalChatMessage>.of(_canonical);
    for (final item in page.items) {
      if (candidate[item.messageId] case final prior?) {
        if (!prior.sameContent(item)) {
          _failure(ChatIssue.malformedResponse);
          _notify();
          return;
        }
      }
      candidate[item.messageId] = item;
    }
    if (page.nextCursor != null &&
        (_usedCursors.contains(page.nextCursor) || page.nextCursor == cursor)) {
      _failure(ChatIssue.malformedResponse);
      _notify();
      return;
    }
    _canonical.clear();
    _canonical.addAll(candidate);
    if (fresh) {
      _historyIds.clear();
      _usedCursors.clear();
    }
    for (final item in page.items) {
      if (!_historyIds.contains(item.messageId))
        _historyIds.add(item.messageId);
    }
    if (cursor != null) _usedCursors.add(cursor);
    _cursor = page.nextCursor;
    _pageSize = pageSize;
    if (mutations == _mutations) _needsReconciliation = false;
    _state = _canonical.isEmpty ? ChatViewState.empty : ChatViewState.loaded;
    _notify();
  }

  /// Reconnect loses server subscriptions/checkpoints: start a NEW snapshot.
  /// A future SignalR adapter must reauthenticate/resubscribe separately.
  Future<void> reconcileAfterReconnect({required int pageSize}) =>
      loadHistory(pageSize: pageSize);
  Future<void> openConversation() async {
    if (!_ready()) return;
    final ticket = _binding;
    final result = await _repository.open();
    if (!_current(ticket)) return;
    if (!result.isSuccess) _failure(result.issue!);
    _notify();
  }

  Future<void> submit(ChatSubmission submission) async {
    if (!_ready() || _sending) return;
    final prior = _submissions[submission.requestId];
    if (prior != null && prior.submission.text != submission.text) {
      _failure(ChatIssue.conflict);
      _notify();
      return;
    }
    if (prior?.state == LocalSubmissionState.confirmed) return;
    final ticket = _binding;
    _sending = true;
    _state = ChatViewState.sending;
    _issue = null;
    _submissions[submission.requestId] =
        LocalChatSubmission(submission, LocalSubmissionState.pending);
    _notify();
    final result = await _repository.submit(submission);
    if (!_current(ticket)) return;
    _sending = false;
    if (result.isSuccess) {
      final value = result.value!.message;
      final existing = _canonical[value.messageId];
      if (existing != null && !existing.sameContent(value)) {
        _submissions[submission.requestId] =
            LocalChatSubmission(submission, LocalSubmissionState.uncertain);
        _needsReconciliation = true;
        _mutations++;
        _failure(ChatIssue.malformedResponse);
        _notify();
        return;
      }
      _canonical[value.messageId] = value;
      _submissions[submission.requestId] = LocalChatSubmission(
          submission, LocalSubmissionState.confirmed, value.messageId);
      _state = ChatViewState.loaded;
      _needsReconciliation = true;
      _mutations++;
    } else {
      final uncertain = result.issue == ChatIssue.uncertain ||
          result.issue == ChatIssue.malformedResponse;
      _submissions[submission.requestId] = LocalChatSubmission(
          submission,
          uncertain
              ? LocalSubmissionState.uncertain
              : LocalSubmissionState.failed);
      _needsReconciliation = uncertain;
      if (uncertain) _mutations++;
      _failure(result.issue!);
    }
    _notify();
  }

  /// Explicit retry ONLY: preserve the original D9 request ID and exact text.
  Future<void> retry(String requestId) async {
    final item = _submissions[requestId];
    if (item != null) await submit(item.submission);
  }

  Future<void> acknowledgeReconciled(String messageId) async {
    if (!_ready() || !_historyIds.contains(messageId)) return;
    final ticket = _binding;
    final result = await _repository.acknowledgeReconciled(messageId);
    if (_current(ticket) && !result.isSuccess) {
      _failure(result.issue!);
      _notify();
    }
    // No read/delivery state is manufactured from this reconciliation checkpoint.
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _lifecycle.removeListener(_onScopeChanged);
    _repository.dispose();
    _clear();
    super.dispose();
  }
}
