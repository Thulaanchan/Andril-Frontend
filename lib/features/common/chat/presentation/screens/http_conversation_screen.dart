import 'dart:math';

import 'package:flutter/material.dart';

import '../../domain/contracts/chat_contract.dart';
import '../viewmodels/chat_viewmodel.dart';

/// Route-owned HTTP conversation screen bound to [ChatViewModel] (e.g.
/// [ChatDependencies.httpDevelopment] for private or group chat).
///
/// Fails closed with an unavailable state when [viewModelBuilder] is null or
/// returns null (never falls back to preview/mock chat data).
class HttpConversationScreen extends StatefulWidget {
  const HttpConversationScreen({
    super.key,
    required this.title,
    this.viewModelBuilder,
  });

  final String title;
  final ChatViewModel? Function()? viewModelBuilder;

  @override
  State<HttpConversationScreen> createState() => _HttpConversationScreenState();
}

class _HttpConversationScreenState extends State<HttpConversationScreen> {
  final TextEditingController _composer = TextEditingController();
  ChatViewModel? _viewModel;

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
    await vm.openConversation();
    if (!mounted) return;
    if (vm.state != ChatViewState.accessDenied &&
        vm.state != ChatViewState.sessionExpired &&
        vm.state != ChatViewState.serviceUnavailable) {
      await vm.loadHistory(pageSize: 50);
    }
  }

  void _onChanged() {
    if (mounted) setState(() {});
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
    if (vm == null || text.isEmpty) return;
    _composer.clear();
    await vm.submit(ChatSubmission(requestId: _newUuid(), text: text));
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
      appBar: AppBar(title: Text(widget.title)),
      body: vm == null
          ? const Center(
              key: ValueKey('chat-unavailable-state'),
              child: Text('Messaging is unavailable.'),
            )
          : Column(
              children: [
                Expanded(
                  child: switch (vm.state) {
                    ChatViewState.loading => const Center(
                        child: CircularProgressIndicator(),
                      ),
                    ChatViewState.accessDenied => const Center(
                        key: ValueKey('chat-access-denied-state'),
                        child: Text('Access denied for this conversation.'),
                      ),
                    ChatViewState.sessionExpired => const Center(
                        child: Text('Session expired. Please sign in again.'),
                      ),
                    ChatViewState.serviceUnavailable ||
                    ChatViewState.recoverableError =>
                      Center(
                        child: TextButton(
                          onPressed: () => _bootstrap(vm),
                          child: const Text('Retry'),
                        ),
                      ),
                    _ => vm.history.isEmpty
                        ? const Center(child: Text('No messages yet.'))
                        : ListView.builder(
                            itemCount: vm.history.length,
                            itemBuilder: (context, index) {
                              final msg = vm.history[index];
                              return ListTile(
                                title: Text(msg.text),
                              );
                            },
                          ),
                  },
                ),
                Padding(
                  padding: const EdgeInsets.all(12),
                  child: Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('chat-composer-input'),
                          controller: _composer,
                          decoration: const InputDecoration(
                            hintText: 'Message',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        key: const ValueKey('chat-send-button'),
                        icon: const Icon(Icons.send),
                        onPressed: _send,
                      ),
                    ],
                  ),
                ),
              ],
            ),
    );
  }
}
