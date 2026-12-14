import 'dart:async';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../../core/security/session/session_controller.dart';
import '../../data/realtime/signalr_chat_hub_client.dart';
import '../../domain/contracts/chat_contract.dart';
import '../../domain/module_config.dart';

/// Scoped production group/module text conversation surface backed by
/// `/api/v1/communication/chat/conversations*` and `/hubs/chat`.
///
/// Enforces module isolation, session revalidation, fail-closed access denial
/// (including block/restriction/revocation), and null MoodTone.
class VerifiedGroupTextChatScreen extends StatefulWidget {
  const VerifiedGroupTextChatScreen({
    super.key,
    required this.api,
    required this.owner,
    required this.module,
    required this.ownProfileId,
    required this.conversationId,
    required this.groupId,
    required this.authorizationChanges,
    required this.isAuthorized,
    this.title = 'Group conversation',
    this.realtimeClientBuilder,
  });

  final AndrilApiClient api;
  final BackendSession owner;
  final AndrilModuleType module;
  final String ownProfileId;
  final String conversationId;
  final String groupId;
  final Listenable authorizationChanges;
  final bool Function() isAuthorized;
  final String title;
  final SignalRChatHubClient? Function()? realtimeClientBuilder;

  @override
  State<VerifiedGroupTextChatScreen> createState() =>
      _VerifiedGroupTextChatScreenState();
}

class _VerifiedGroupTextChatScreenState
    extends State<VerifiedGroupTextChatScreen> {
  final TextEditingController _draft = TextEditingController();
  List<({CanonicalChatMessage message, bool own})> _messages = const [];
  bool _busy = false;
  bool _denied = false;
  bool _ready = false;
  bool _olderAvailable = true;
  String? _error;
  ({String id, String text})? _pendingSend;
  int _generation = 0;
  SignalRChatHubClient? _realtime;
  StreamSubscription<SignalRHubEvent>? _realtimeSub;

  NotificationModuleWireValue get _wireModule => switch (widget.module) {
    AndrilModuleType.learning => NotificationModuleWireValue.learning,
    AndrilModuleType.hobbies => NotificationModuleWireValue.hobbies,
    AndrilModuleType.social => NotificationModuleWireValue.social,
  };

  bool get _current {
    try {
      return !_denied &&
          widget.isAuthorized() &&
          canonicalChatId(widget.conversationId) == widget.conversationId &&
          widget.groupId.trim().isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  void _authorize() {
    if (!_current) throw const HandoffFailure(HandoffIssue.forbidden);
  }

  @override
  void initState() {
    super.initState();
    widget.authorizationChanges.addListener(_changed);
    _connectRealtime();
    _bootstrap();
  }

  Future<void> _connectRealtime() async {
    final builder = widget.realtimeClientBuilder;
    if (builder == null || !_current) return;
    final client = builder();
    if (client == null) return;
    _realtime = client;
    _realtimeSub = client.events.listen((SignalRHubEvent event) {
      if (!mounted || !_current) return;
      if (event.target == 'ConversationAccessRevoked') {
        _generation++;
        _draft.clear();
        _pendingSend = null;
        _disposeRealtime();
        setState(() {
          _denied = true;
          _messages = const [];
          _error = null;
          _ready = false;
          _busy = false;
        });
      } else if (event.target == 'MessageCreated') {
        _loadHistory();
      }
    });
    try {
      await client.connect();
      if (!mounted || !_current) {
        await _disposeRealtime();
        return;
      }
      await client.joinConversation(_wireModule.value, widget.conversationId);
    } catch (_) {
      // Manual refresh remains available if SignalR connection fails.
    }
  }

  Future<void> _disposeRealtime() async {
    await _realtimeSub?.cancel();
    _realtimeSub = null;
    final client = _realtime;
    _realtime = null;
    if (client != null) {
      await client.dispose();
    }
  }

  @override
  void didUpdateWidget(covariant VerifiedGroupTextChatScreen old) {
    super.didUpdateWidget(old);
    if (old.authorizationChanges != widget.authorizationChanges) {
      old.authorizationChanges.removeListener(_changed);
      widget.authorizationChanges.addListener(_changed);
    }
    if (old.api != widget.api ||
        old.owner != widget.owner ||
        old.module != widget.module ||
        old.ownProfileId != widget.ownProfileId ||
        old.conversationId != widget.conversationId ||
        old.groupId != widget.groupId) {
      _denied = true;
    }
    _changed();
  }

  void _changed() {
    if (mounted && !_current) {
      _generation++;
      _draft.clear();
      _pendingSend = null;
      _disposeRealtime();
      setState(() {
        _denied = true;
        _messages = const [];
        _error = null;
        _ready = false;
        _busy = false;
      });
    }
  }

  bool _accept(int ticket) => mounted && ticket == _generation && _current;

  bool _denial(Object error) =>
      error is HandoffFailure &&
      (error.issue == HandoffIssue.forbidden ||
          error.issue == HandoffIssue.reauthenticationRequired);

  void _fail(int ticket, Object error, {required bool writing}) {
    if (!_accept(ticket)) return;
    if (_denial(error)) {
      _generation++;
      _draft.clear();
      _pendingSend = null;
      _disposeRealtime();
      setState(() {
        _denied = true;
        _messages = const [];
        _ready = false;
        _busy = false;
      });
      return;
    }
    setState(() {
      _messages = const [];
      _ready = false;
      _busy = false;
      _error = writing
          ? 'Message result not confirmed. Refresh history, then retry the same message.'
          : 'Group conversation unavailable. Refresh to try again.';
    });
  }

  Future<void> _bootstrap() async {
    if (!_current) {
      _changed();
      return;
    }
    if (_busy) return;
    final ticket = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
      _ready = false;
    });
    try {
      await widget.api.createOrSyncGroupChatConversation(
        widget.owner,
        module: _wireModule,
        conversationId: widget.conversationId,
        groupId: widget.groupId,
        authorizeAccess: _authorize,
      );
      if (!_accept(ticket)) return;
      await _loadHistory(ticketOverride: ticket);
    } catch (error) {
      _fail(ticket, error, writing: false);
    }
  }

  Future<void> _loadHistory({int? ticketOverride, bool older = false}) async {
    if (!_current) {
      _changed();
      return;
    }
    if (ticketOverride == null && _busy) return;
    if (older && (_messages.isEmpty || !_olderAvailable)) return;
    final previous = older
        ? _messages
        : const <({CanonicalChatMessage message, bool own})>[];
    final before = older ? previous.first.message.createdAtUtc : null;
    final ticket = ticketOverride ?? ++_generation;
    if (ticketOverride == null) {
      setState(() {
        _busy = true;
        _error = null;
        _ready = false;
      });
    }
    try {
      final items = await widget.api.readChatMessages(
        widget.owner,
        module: _wireModule,
        conversationId: widget.conversationId,
        beforeUtc: before,
        authorizeAccess: _authorize,
      );
      final own = canonicalChatId(widget.ownProfileId);
      final messages = <({CanonicalChatMessage message, bool own})>[
        ...previous,
      ];
      final ids = <String>{for (final item in previous) item.message.messageId};
      for (final raw in items) {
        if (raw is! Map ||
            raw['messageId'] is! String ||
            raw['conversationId'] is! String ||
            raw['text'] is! String ||
            raw['createdAtUtc'] is! String) {
          throw const FormatException('Invalid group message projection.');
        }
        final msgId = raw['messageId'] as String;
        final convId = raw['conversationId'] as String;
        if (convId != widget.conversationId || !ids.add(msgId)) {
          throw const FormatException('Invalid group conversation projection.');
        }
        final sender = raw['senderProfileId']?.toString();
        messages.add((
          message: CanonicalChatMessage(
            messageId: msgId,
            conversationId: convId,
            module: widget.module,
            text: raw['text'] as String,
            serverTimestamp: raw['createdAtUtc'] as String,
          ),
          own: sender != null && canonicalChatId(sender) == own,
        ));
      }
      if (!_accept(ticket)) return;
      final pending = _pendingSend;
      if (pending != null &&
          messages.any(
            (item) =>
                item.own &&
                item.message.messageId == pending.id &&
                item.message.text == pending.text,
          )) {
        _pendingSend = null;
        _draft.clear();
      }
      messages.sort(
        (a, b) => a.message.createdAtUtc.compareTo(b.message.createdAtUtc),
      );
      setState(() {
        _messages = List.unmodifiable(messages);
        _olderAvailable = items.isNotEmpty;
        _busy = false;
        _ready = true;
      });
    } catch (error) {
      _fail(ticket, error, writing: false);
    }
  }

  Future<void> _send() async {
    if (!_current || !_ready || _busy || _draft.text.trim().isEmpty) return;
    final submission = _pendingSend ??= (
      id: const Uuid().v4(),
      text: _draft.text,
    );
    final ticket = ++_generation;
    final id = submission.id;
    setState(() {
      _busy = true;
      _ready = false;
      _error = null;
    });
    try {
      await widget.api.sendChatTextMessage(
        widget.owner,
        module: _wireModule,
        conversationId: widget.conversationId,
        messageId: id,
        text: submission.text,
        authorizeAccess: _authorize,
      );
      if (!_accept(ticket)) return;
      _draft.clear();
      _pendingSend = null;
      setState(() => _busy = false);
      await _loadHistory();
    } catch (error) {
      // Preserve the exact message ID and text for an explicit retry.
      _fail(ticket, error, writing: true);
    }
  }

  @override
  void dispose() {
    _generation++;
    widget.authorizationChanges.removeListener(_changed);
    _disposeRealtime();
    _draft.dispose();
    _messages = const [];
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_current) {
      return Scaffold(
        appBar: AppBar(title: Text(widget.title)),
        body: const Center(child: Text('Conversation access unavailable.')),
      );
    }
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
        actions: [
          IconButton(
            onPressed: _busy ? null : _loadHistory,
            tooltip: 'Refresh recent messages',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (_error != null)
              Padding(padding: const EdgeInsets.all(12), child: Text(_error!)),
            if (_busy) const LinearProgressIndicator(),
            if (_messages.isNotEmpty)
              TextButton(
                onPressed: _ready && !_busy && _olderAvailable
                    ? () => _loadHistory(older: true)
                    : null,
                child: const Text('Load older messages'),
              ),
            Expanded(
              child: _messages.isEmpty
                  ? Center(child: Text(_ready ? 'No recent messages' : ''))
                  : ListView.builder(
                      padding: const EdgeInsets.all(12),
                      itemCount: _messages.length,
                      itemBuilder: (_, i) {
                        final item = _messages[i];
                        return Align(
                          alignment: item.own
                              ? Alignment.centerRight
                              : Alignment.centerLeft,
                          child: Card(
                            child: Padding(
                              padding: const EdgeInsets.all(12),
                              child: Text(item.message.text),
                            ),
                          ),
                        );
                      },
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      key: const ValueKey('group-chat-composer'),
                      controller: _draft,
                      enabled: _ready && !_busy && _pendingSend == null,
                      decoration: const InputDecoration(labelText: 'Message'),
                      minLines: 1,
                      maxLines: 4,
                    ),
                  ),
                  IconButton(
                    key: const ValueKey('group-chat-send'),
                    onPressed: _ready && !_busy ? _send : null,
                    tooltip: _pendingSend == null
                        ? 'Send message'
                        : 'Retry message',
                    icon: const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
