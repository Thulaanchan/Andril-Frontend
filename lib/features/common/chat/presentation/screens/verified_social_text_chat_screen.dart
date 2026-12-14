import 'dart:async';

import '../../../audio_calls/presentation/screens/verified_call_screen.dart';
import '../../../live_streaming/presentation/verified_live_stream_screen.dart';
import '../../../virtual_gifts/presentation/screens/verified_gift_picker.dart';

import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../../core/network/api_client/andril_api_client.dart';
import '../../../../../core/security/session/session_controller.dart';
import '../../data/realtime/signalr_chat_hub_client.dart';
import '../../domain/contracts/chat_contract.dart';
import '../../domain/module_config.dart';

/// Scoped HTTP text-only conversation surface. Never uses preview chat state,
/// invented read receipts, or unapproved attachment/MoodTone transport.
class VerifiedSocialTextChatScreen extends StatefulWidget {
  final VoidCallback? onBuyCoins;
  final AndrilApiClient api;
  final BackendSession owner;
  final AndrilModuleType module;
  final String ownProfileId, peerProfileId, conversationId;
  final Listenable authorizationChanges;
  final bool Function() isAuthorized;
  final SignalRChatHubClient? Function()? realtimeClientBuilder;
  const VerifiedSocialTextChatScreen({
    super.key,
    required this.api,
    required this.owner,
    required this.ownProfileId,
    required this.peerProfileId,
    required this.conversationId,
    required this.authorizationChanges,
    required this.isAuthorized,
    this.module = AndrilModuleType.social,
    this.realtimeClientBuilder,
    this.onBuyCoins,
  });

  @override
  State<VerifiedSocialTextChatScreen> createState() =>
      _VerifiedSocialTextChatScreenState();
}

class _VerifiedSocialTextChatScreenState
    extends State<VerifiedSocialTextChatScreen> {
  final _draft = TextEditingController();
  final _communicationAuthorization = ValueNotifier<int>(0);
  Listenable get _communicationChanges => Listenable.merge([
    widget.authorizationChanges,
    _communicationAuthorization,
  ]);
  List<({CanonicalChatMessage message, bool own})> _messages = const [];
  bool _busy = false, _denied = false, _ready = false;
  bool _olderAvailable = true;
  String? _error;
  ({String id, String text})? _pendingSend;
  int _generation = 0;
  SignalRChatHubClient? _realtime;
  StreamSubscription<SignalRHubEvent>? _realtimeSub;
  Timer? _incomingCallPoll;
  bool _openingIncomingCall = false;
  String? _presentedIncomingCallId;
  NotificationModuleWireValue get _wire =>
      NotificationModuleWireValue.values.byName(widget.module.name);

  bool get _current {
    try {
      return !_denied &&
          widget.isAuthorized() &&
          canonicalChatId(widget.ownProfileId) !=
              canonicalChatId(widget.peerProfileId) &&
          canonicalChatId(widget.conversationId) == widget.conversationId;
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
    _load();
    unawaited(_checkIncomingCall());
    _incomingCallPoll = Timer.periodic(
      const Duration(seconds: 8),
      (_) => unawaited(_checkIncomingCall()),
    );
  }

  Future<void> _checkIncomingCall() async {
    if (!_current || _openingIncomingCall) return;
    try {
      final calls = await widget.api.listIncomingCalls(
        widget.owner,
        module: _wire,
        authorizeAccess: _authorize,
      );
      if (!_current || !mounted) return;
      Map<String, Object?>? call;
      for (final item in calls) {
        if (item['conversationId'] == widget.conversationId) {
          call = item;
          break;
        }
      }
      if (call == null) {
        _presentedIncomingCallId = null;
        return;
      }
      final incoming = call;
      final callId = incoming['callId']! as String;
      if (_presentedIncomingCallId == callId) return;
      _presentedIncomingCallId = callId;
      _openingIncomingCall = true;
      await Navigator.of(context).push<void>(
        MaterialPageRoute<void>(
          builder: (_) => VerifiedCallScreen(
            api: widget.api,
            owner: widget.owner,
            module: widget.module,
            ownProfileId: widget.ownProfileId,
            peerProfileId: widget.peerProfileId,
            conversationId: widget.conversationId,
            video: incoming['callType'] == 'video',
            callId: callId,
            changes: _communicationChanges,
            isAuthorized: () => mounted && _current,
          ),
        ),
      );
    } catch (error) {
      if (error is HandoffFailure &&
          (error.issue == HandoffIssue.forbidden ||
              error.issue == HandoffIssue.reauthenticationRequired)) {
        _revoke();
      }
    } finally {
      _openingIncomingCall = false;
    }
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
        _revoke();
      } else if (event.target == 'MessageCreated') {
        _load();
      }
    });
    try {
      await client.connect();
      if (!mounted || !_current) {
        await _disposeRealtime();
        return;
      }
      await client.joinConversation(widget.module.name, widget.conversationId);
    } catch (_) {
      // Fall back cleanly to manual refresh without exposing mock/dev transports.
    }
  }

  Future<void> _disposeRealtime() async {
    final sub = _realtimeSub;
    _realtimeSub = null;
    final client = _realtime;
    _realtime = null;
    if (client != null) {
      await client.dispose();
    }
    await sub?.cancel();
  }

  @override
  void didUpdateWidget(covariant VerifiedSocialTextChatScreen old) {
    super.didUpdateWidget(old);
    if (old.authorizationChanges != widget.authorizationChanges) {
      old.authorizationChanges.removeListener(_changed);
      widget.authorizationChanges.addListener(_changed);
    }
    if (old.api != widget.api ||
        old.owner != widget.owner ||
        old.ownProfileId != widget.ownProfileId ||
        old.peerProfileId != widget.peerProfileId ||
        old.conversationId != widget.conversationId ||
        old.module != widget.module) {
      _revoke(afterFrame: true);
    } else if (!_current) {
      _revoke(afterFrame: true);
    }
  }

  void _changed() {
    if (mounted && !_current) _revoke();
  }

  void _revoke({bool afterFrame = false}) {
    if (!mounted || _denied) return;
    _generation++;
    _draft.clear();
    _pendingSend = null;
    unawaited(_disposeRealtime());
    setState(() {
      _denied = true;
      _messages = const [];
      _error = null;
      _ready = false;
      _busy = false;
    });
    if (afterFrame) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _communicationAuthorization.value++;
      });
    } else {
      _communicationAuthorization.value++;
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
      _revoke();
      return;
    }
    setState(() {
      _messages = const [];
      _ready = false;
      _busy = false;
      _error = writing
          ? 'Message result not confirmed. Refresh history, then retry the same message.'
          : 'Conversation history unavailable. Refresh to try again.';
    });
  }

  Future<void> _load({bool older = false}) async {
    if (!_current) {
      _changed();
      return;
    }
    if (_busy) return;
    if (older && (_messages.isEmpty || !_olderAvailable)) return;
    final previous = older
        ? _messages
        : const <({CanonicalChatMessage message, bool own})>[];
    final before = older ? previous.first.message.createdAtUtc : null;
    final ticket = ++_generation;
    setState(() {
      _busy = true;
      _error = null;
      _ready = false;
      _messages = const [];
    });
    try {
      final items = await widget.api.readChatMessages(
        widget.owner,
        module: _wire,
        conversationId: widget.conversationId,
        beforeUtc: before,
        authorizeAccess: _authorize,
      );
      final messages = <({CanonicalChatMessage message, bool own})>[
        ...previous,
      ];
      final ids = <String>{for (final item in previous) item.message.messageId};
      final own = canonicalChatId(widget.ownProfileId);
      final peer = canonicalChatId(widget.peerProfileId);
      for (final raw in items) {
        if (raw is! Map<String, dynamic> ||
            raw['senderProfileId'] is! String ||
            raw['messageId'] is! String ||
            raw['conversationId'] is! String ||
            raw['text'] is! String ||
            raw['createdAtUtc'] is! String) {
          throw const FormatException('Invalid message projection.');
        }
        final sender = canonicalChatId(raw['senderProfileId'] as String);
        final message = CanonicalChatMessage(
          messageId: raw['messageId'] as String,
          conversationId: raw['conversationId'] as String,
          module: widget.module,
          text: raw['text'] as String,
          serverTimestamp: raw['createdAtUtc'] as String,
        );
        if ((sender != own && sender != peer) ||
            message.conversationId != widget.conversationId ||
            !ids.add(message.messageId)) {
          throw const FormatException('Invalid conversation projection.');
        }
        messages.add((message: message, own: sender == own));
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
        module: _wire,
        conversationId: widget.conversationId,
        messageId: id,
        text: submission.text,
        authorizeAccess: _authorize,
      );
      if (!_accept(ticket)) return;
      _draft.clear();
      _pendingSend = null;
      setState(() {
        _busy = false;
      });
      await _load();
    } catch (error) {
      // Preserve the exact message ID and text for an explicit retry.
      _fail(ticket, error, writing: true);
    }
  }

  void _call(bool video) {
    if (!_current || _busy) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => VerifiedCallScreen(
          api: widget.api,
          owner: widget.owner,
          module: widget.module,
          ownProfileId: widget.ownProfileId,
          peerProfileId: widget.peerProfileId,
          conversationId: widget.conversationId,
          video: video,
          changes: _communicationChanges,
          isAuthorized: () => mounted && _current,
        ),
      ),
    );
  }

  Future<void> _hostLiveStream() async {
    if (!_current || _busy) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => VerifiedLiveStreamScreen(
          api: widget.api,
          owner: widget.owner,
          module: widget.module,
          conversationId: widget.conversationId,
          ownProfileId: widget.ownProfileId,
          authorizationChanges: _communicationChanges,
          isAuthorized: () => mounted && _current,
          host: true,
        ),
      ),
    );
  }

  Future<void> _joinLiveStream() async {
    if (!_current || _busy) return;
    final input = TextEditingController();
    final id = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Join live stream'),
        content: TextField(
          controller: input,
          keyboardType: TextInputType.text,
          decoration: const InputDecoration(labelText: 'Stream ID'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, input.text.trim()),
            child: const Text('Join'),
          ),
        ],
      ),
    );
    input.dispose();
    if (id == null || id.isEmpty || !mounted || !_current) return;
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => VerifiedLiveStreamScreen(
          api: widget.api,
          owner: widget.owner,
          module: widget.module,
          conversationId: widget.conversationId,
          ownProfileId: widget.ownProfileId,
          authorizationChanges: _communicationChanges,
          isAuthorized: () => mounted && _current,
          host: false,
          streamId: id,
        ),
      ),
    );
  }

  @override
  void dispose() {
    _generation++;
    _incomingCallPoll?.cancel();
    _denied = true;
    _communicationAuthorization.value++;
    _communicationAuthorization.dispose();
    widget.authorizationChanges.removeListener(_changed);
    _disposeRealtime();
    _draft.dispose();
    _messages = const [];
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (!_current)
      return Scaffold(
        appBar: AppBar(title: const Text('Conversation')),
        body: const Center(child: Text('Conversation access unavailable.')),
      );
    return Scaffold(
      appBar: AppBar(
        title: const Text('Private conversation'),
        actions: [
          IconButton(
            tooltip: 'Check incoming calls',
            icon: const Icon(Icons.call_received_outlined),
            onPressed: _current ? () => unawaited(_checkIncomingCall()) : null,
          ),
          IconButton(
            tooltip: 'Start live stream',
            icon: const Icon(Icons.live_tv_outlined),
            onPressed: _current && !_busy ? _hostLiveStream : null,
          ),
          IconButton(
            tooltip: 'Join live stream',
            icon: const Icon(Icons.connected_tv_outlined),
            onPressed: _current && !_busy ? _joinLiveStream : null,
          ),
          IconButton(
            tooltip: 'Virtual gifts',
            icon: const Icon(Icons.card_giftcard),
            onPressed: !_current || _busy
                ? null
                : () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    builder: (_) => VerifiedGiftPicker(
                      api: widget.api,
                      owner: widget.owner,
                      module: AndrilModuleConfig.forType(widget.module),
                      recipientProfile: widget.peerProfileId,
                      changes: _communicationChanges,
                      isAuthorized: () => mounted && _current,
                      onBuyCoins: () {
                        Navigator.of(context).pop();
                        widget.onBuyCoins?.call();
                      },
                    ),
                  ),
          ),
          IconButton(
            onPressed: _busy ? null : _load,
            tooltip: 'Refresh recent messages',
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: [
            const Padding(
              padding: EdgeInsets.all(12),
              child: Text('Conversation history • refresh for recent messages'),
            ),
            if (_error != null)
              Padding(padding: const EdgeInsets.all(12), child: Text(_error!)),
            if (_busy) const LinearProgressIndicator(),
            if (_messages.isNotEmpty)
              TextButton(
                onPressed: _ready && !_busy && _olderAvailable
                    ? () => _load(older: true)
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
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.own ? 'You' : 'Match',
                                    style: Theme.of(
                                      context,
                                    ).textTheme.labelSmall,
                                  ),
                                  Text(item.message.text),
                                ],
                              ),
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
                  IconButton(
                    tooltip: 'Audio call',
                    onPressed: _ready && !_busy ? () => _call(false) : null,
                    icon: const Icon(Icons.call_outlined),
                  ),
                  IconButton(
                    tooltip: 'Video call',
                    onPressed: _ready && !_busy ? () => _call(true) : null,
                    icon: const Icon(Icons.videocam_outlined),
                  ),
                  Expanded(
                    child: TextField(
                      controller: _draft,
                      enabled: _ready && !_busy && _pendingSend == null,
                      decoration: const InputDecoration(labelText: 'Message'),
                      minLines: 1,
                      maxLines: 4,
                    ),
                  ),
                  IconButton(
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
