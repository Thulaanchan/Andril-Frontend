import 'package:flutter/material.dart';

/// The gateway must bind the current authenticated module profile and verify
/// membership on every load and send. Route arguments are never authority.
abstract interface class GroupMessagingGateway {
  Future<GroupMessagingSnapshot> load(String groupId);
  Future<bool> send(String groupId, String text);
}

enum GroupMessagingStatus { ready, denied, unavailable, error }

@immutable
class GroupMessage {
  final String sender;
  final String text;
  final String timestamp;

  const GroupMessage({
    required this.sender,
    required this.text,
    required this.timestamp,
  });
}

@immutable
class GroupMessagingSnapshot {
  final String groupId;
  final String title;
  final GroupMessagingStatus status;
  final List<GroupMessage> messages;
  final int? memberCount;

  const GroupMessagingSnapshot({
    required this.groupId,
    required this.title,
    required this.status,
    this.messages = const [],
    this.memberCount,
  });
}

/// Common group conversation UI. It never displays messages or enables the
/// composer until a trusted gateway confirms the requested group membership.
class GroupMessagingScreen extends StatefulWidget {
  final String groupId;
  final String moduleName;
  final Color accentColor;
  final GroupMessagingGateway? gateway;

  const GroupMessagingScreen({
    super.key,
    required this.groupId,
    required this.moduleName,
    required this.accentColor,
    this.gateway,
  });

  @override
  State<GroupMessagingScreen> createState() => _GroupMessagingScreenState();
}

class _GroupMessagingScreenState extends State<GroupMessagingScreen> {
  final _composer = TextEditingController();
  GroupMessagingSnapshot? _snapshot;
  bool _loading = true;
  bool _sending = false;
  String? _sendError;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  @override
  void didUpdateWidget(covariant GroupMessagingScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.groupId != widget.groupId ||
        oldWidget.gateway != widget.gateway ||
        oldWidget.moduleName != widget.moduleName) {
      _composer.clear();
      _snapshot = null;
      _sendError = null;
      _reload();
    }
  }

  @override
  void dispose() {
    _generation++;
    _composer.dispose();
    super.dispose();
  }

  Future<void> _reload() async {
    final ticket = ++_generation;
    final gateway = widget.gateway;
    if (gateway == null || widget.groupId.trim().isEmpty) {
      if (mounted) {
        setState(() {
          _loading = false;
          _snapshot = null;
        });
      }
      return;
    }
    if (mounted) setState(() => _loading = true);
    GroupMessagingSnapshot? result;
    try {
      result = await gateway.load(widget.groupId);
    } catch (_) {
      result = null;
    }
    if (!mounted || ticket != _generation) return;
    setState(() {
      _loading = false;
      _snapshot = result?.groupId == widget.groupId ? result : null;
    });
  }

  Future<void> _send() async {
    final text = _composer.text.trim();
    final snapshot = _snapshot;
    final gateway = widget.gateway;
    if (_sending ||
        text.isEmpty ||
        gateway == null ||
        snapshot?.status != GroupMessagingStatus.ready ||
        snapshot?.groupId != widget.groupId) return;
    final ticket = _generation;
    setState(() {
      _sending = true;
      _sendError = null;
    });
    bool accepted = false;
    try {
      accepted = await gateway.send(widget.groupId, text);
    } catch (_) {
      accepted = false;
    }
    if (!mounted || ticket != _generation) return;
    setState(() {
      _sending = false;
      _sendError = accepted ? null : 'Message could not be sent. Retry.';
      if (accepted) _composer.clear();
    });
    if (accepted) await _reload();
  }

  @override
  Widget build(BuildContext context) {
    final snapshot = _snapshot;
    final ready = !_loading && snapshot?.status == GroupMessagingStatus.ready;
    final title = ready ? snapshot!.title : 'Group Messaging';
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (ready && snapshot!.memberCount != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Center(child: Text('${snapshot.memberCount} members')),
            ),
        ],
      ),
      body: SafeArea(
        child: Column(children: [
          Expanded(child: _body(context)),
          if (ready) ...[
            if (_sendError != null)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Text(_sendError!,
                    key: const Key('group_send_error'),
                    style:
                        TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: Row(children: [
                Expanded(
                  child: TextField(
                    key: const Key('group_composer'),
                    controller: _composer,
                    maxLength: 500,
                    maxLines: 3,
                    minLines: 1,
                    decoration: const InputDecoration(
                      hintText: 'Message the group',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                IconButton.filled(
                  key: const Key('group_send'),
                  onPressed: _sending ? null : _send,
                  icon: const Icon(Icons.send),
                  tooltip: 'Send message',
                ),
              ]),
            ),
          ],
        ]),
      ),
    );
  }

  Widget _body(BuildContext context) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    final snapshot = _snapshot;
    if (snapshot?.status != GroupMessagingStatus.ready) {
      final message = switch (snapshot?.status) {
        GroupMessagingStatus.denied => 'Group membership is required.',
        GroupMessagingStatus.error => 'Group messages could not be loaded.',
        _ => 'Group messaging is currently unavailable.',
      };
      return Center(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(Icons.forum_outlined, size: 48, color: widget.accentColor),
          const SizedBox(height: 12),
          Text(message, key: const Key('group_state_message')),
          if (widget.gateway != null &&
              snapshot?.status == GroupMessagingStatus.error)
            TextButton(onPressed: _reload, child: const Text('Retry')),
        ]),
      );
    }
    if (snapshot!.messages.isEmpty) {
      return const Center(child: Text('No group messages yet.'));
    }
    return ListView.builder(
      key: const Key('group_messages'),
      padding: const EdgeInsets.all(16),
      itemCount: snapshot.messages.length,
      itemBuilder: (_, index) {
        final message = snapshot.messages[index];
        return Card(
          child: ListTile(
            title: Text(message.sender),
            subtitle: Text(message.text),
            trailing: Text(message.timestamp),
          ),
        );
      },
    );
  }
}
