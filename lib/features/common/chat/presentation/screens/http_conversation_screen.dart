import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/contracts/chat_contract.dart';
import '../viewmodels/chat_viewmodel.dart';

/// Route-owned HTTP conversation. Missing bindings fail closed.
class HttpConversationScreen extends StatefulWidget {
  const HttpConversationScreen(
      {super.key, required this.title, this.viewModelBuilder});
  final String title;
  final ChatViewModel? Function()? viewModelBuilder;
  @override
  State<HttpConversationScreen> createState() => _HttpConversationScreenState();
}

class _HttpConversationScreenState extends State<HttpConversationScreen> {
  final TextEditingController _composer = TextEditingController();
  ChatViewModel? _viewModel;
  bool _busy = true;
  bool get _canSend =>
      !_busy &&
      (_viewModel?.state == ChatViewState.loaded ||
          _viewModel?.state == ChatViewState.empty);
  bool _terminal(ChatViewState state) =>
      state == ChatViewState.accessDenied ||
      state == ChatViewState.sessionExpired;

  @override
  void initState() {
    super.initState();
    final vm = widget.viewModelBuilder?.call();
    if (vm != null) {
      _viewModel = vm..addListener(_onChanged);
      _bootstrap(vm);
    }
  }

  Future<void> _bootstrap(ChatViewModel vm) async {
    if (mounted) setState(() => _busy = true);
    try {
      await vm.openConversation();
      if (!mounted || _terminal(vm.state)) return;
      await vm.loadHistory(pageSize: 50);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _onChanged() {
    if (!mounted) return;
    if (_terminal(_viewModel!.state)) _composer.clear();
    setState(() {});
  }

  static String _newUuid() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int v) => v.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  Future<void> _send() async {
    final vm = _viewModel;
    final text = _composer.text.trim();
    if (vm == null || text.isEmpty || !_canSend) return;
    final submission = ChatSubmission(requestId: _newUuid(), text: text);
    // Preserve the exact draft and request ID in the existing submission ledger.
    _composer.clear();
    await _submit(vm, submission);
  }

  Future<void> _submit(ChatViewModel vm, ChatSubmission submission) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await vm.submit(submission);
      if (!mounted || _terminal(vm.state)) return;
      if (vm.submissions[submission.requestId]?.state ==
          LocalSubmissionState.confirmed) {
        await vm.loadHistory(pageSize: 50);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _submission(LocalChatSubmission item) => ListTile(
        key: ValueKey('chat-submission-${item.submission.requestId}'),
        title: Text(item.submission.text),
        subtitle: Text(switch (item.state) {
          LocalSubmissionState.pending => 'Sending…',
          LocalSubmissionState.confirmed =>
            'Saved. Refresh history to see this message.',
          LocalSubmissionState.failed => 'Message could not be sent.',
          LocalSubmissionState.uncertain =>
            'Send status unknown. Refresh history before retrying.',
        }),
        trailing: item.state == LocalSubmissionState.failed ||
                item.state == LocalSubmissionState.uncertain
            ? TextButton(
                onPressed:
                    _busy ? null : () => _submit(_viewModel!, item.submission),
                child: const Text('Retry send'),
              )
            : null,
      );

  Widget _history(ChatViewModel vm) {
    if (vm.state == ChatViewState.initial ||
        vm.state == ChatViewState.loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (vm.state == ChatViewState.accessDenied) {
      return const Center(
          key: ValueKey('chat-access-denied-state'),
          child: Text('Access denied for this conversation.'));
    }
    if (vm.state == ChatViewState.sessionExpired) {
      return const Center(
          child: Text('Session expired. Please sign in again.'));
    }
    return ListView(
      padding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        if (vm.state == ChatViewState.serviceUnavailable ||
            vm.state == ChatViewState.recoverableError)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Column(children: [
              Text(vm.state == ChatViewState.serviceUnavailable
                  ? 'Messaging is unavailable.'
                  : 'Messaging could not be updated.'),
              TextButton(
                  onPressed: _busy ? null : () => _bootstrap(vm),
                  child: const Text('Retry')),
            ]),
          ),
        if (vm.history.isEmpty && vm.submissions.isEmpty && _canSend)
          const Center(child: Text('No messages yet.')),
        for (final msg in vm.history) ListTile(title: Text(msg.text)),
        for (final item in vm.submissions.values)
          if (!vm.history
              .any((msg) => msg.messageId == item.canonicalMessageId))
            _submission(item),
        if (vm.nextCursor != null)
          TextButton(
              onPressed: _busy ? null : vm.loadMore,
              child: const Text('Load older messages')),
      ],
    );
  }

  @override
  void dispose() {
    _composer.dispose();
    _viewModel?.removeListener(_onChanged);
    _viewModel?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final vm = _viewModel;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title), actions: [
        if (vm != null && !_terminal(vm.state))
          IconButton(
            tooltip: 'Refresh message history',
            icon: const Icon(Icons.refresh),
            onPressed: _busy ? null : () => _bootstrap(vm),
          ),
      ]),
      body: vm == null
          ? const Center(
              key: ValueKey('chat-unavailable-state'),
              child: Text('Messaging is unavailable.'))
          : SafeArea(
              child: Column(children: [
              Expanded(child: _history(vm)),
              Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(children: [
                    Expanded(
                        child: TextField(
                      key: const ValueKey('chat-composer-input'),
                      controller: _composer,
                      enabled: _canSend,
                      decoration: const InputDecoration(
                          hintText: 'Message', border: OutlineInputBorder()),
                    )),
                    const SizedBox(width: 8),
                    IconButton(
                      key: const ValueKey('chat-send-button'),
                      tooltip: 'Send message',
                      icon: const Icon(Icons.send),
                      onPressed: _canSend ? _send : null,
                    ),
                  ])),
            ])),
    );
  }
}
