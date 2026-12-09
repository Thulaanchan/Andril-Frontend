import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';

/// Shared M1 AI Chat Box Sheet integrated in Hobbies.
///
/// Enforces the binding 500-character limit across both Free and Premium tiers
/// and never reads or exposes MoodTone (excluded from Hobbies per DEC-20261111-MOOD-01).
class HobbiesAiAssistantSheet extends StatefulWidget {
  const HobbiesAiAssistantSheet({
    super.key,
    this.isAvailable = false,
    this.isPremium = false,
    this.onSubmitPrompt,
  });

  /// Strict binding cap for both Free & Premium tiers.
  static const int maxPromptCharacters = 500;

  final bool isAvailable;
  final bool isPremium;
  final Future<String> Function(String prompt)? onSubmitPrompt;

  static Future<void> show(
    BuildContext context, {
    bool isAvailable = false,
    bool isPremium = false,
    Future<String> Function(String prompt)? onSubmitPrompt,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => HobbiesAiAssistantSheet(
        isAvailable: isAvailable,
        isPremium: isPremium,
        onSubmitPrompt: onSubmitPrompt,
      ),
    );
  }

  @override
  State<HobbiesAiAssistantSheet> createState() =>
      _HobbiesAiAssistantSheetState();
}

class _HobbiesAiAssistantSheetState extends State<HobbiesAiAssistantSheet> {
  final TextEditingController _controller = TextEditingController();
  final List<(bool isUser, String text)> _messages = <(bool, String)>[];
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_sending) return;
    final prompt = _controller.text.trim();
    if (prompt.isEmpty) {
      setState(() => _error = 'Enter a message before sending.');
      return;
    }
    if (prompt.length > HobbiesAiAssistantSheet.maxPromptCharacters) {
      setState(() {
        _error =
            'Messages are limited to ${HobbiesAiAssistantSheet.maxPromptCharacters} characters for all tiers.';
      });
      return;
    }
    if (!widget.isAvailable || widget.onSubmitPrompt == null) {
      setState(() {
        _error = 'Hobbies AI is currently unavailable. Please try again later.';
      });
      return;
    }

    setState(() {
      _error = null;
      _sending = true;
      _messages.add((true, prompt));
      _controller.clear();
    });

    try {
      final reply = await widget.onSubmitPrompt!(prompt);
      if (!mounted) return;
      if (reply.trim().isEmpty) {
        throw StateError('Empty AI response');
      }
      setState(() {
        _sending = false;
        _messages.add((false, reply));
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sending = false;
        _error = 'AI response failed. Try again when the service is online.';
        if (_controller.text.isEmpty) _controller.text = prompt;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final tierLabel = widget.isPremium
        ? 'Premium • 500 char max'
        : 'Free • 500 char max';

    return SafeArea(
      child: SingleChildScrollView(
        child: Padding(
          padding: EdgeInsets.fromLTRB(
            16,
            16,
            16,
            MediaQuery.of(context).viewInsets.bottom + 16,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 8,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: <Widget>[
                  const Icon(
                    Icons.auto_awesome_rounded,
                    color: HobbiesColors.primary,
                  ),
                  const SizedBox(width: 8),
                  const Text(
                    'Hobbies AI Assistant',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  Text(
                    tierLabel,
                    style: Theme.of(context).textTheme.labelMedium,
                  ),
                ],
              ),
              if (!widget.isAvailable)
                const Padding(
                  padding: EdgeInsets.only(top: 8),
                  child: Text(
                    'Hobbies AI is currently unavailable. Please try again later.',
                    style: TextStyle(
                      fontSize: 12.5,
                      color: HobbiesTheme.textSecondary,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              if (_messages.isNotEmpty)
                ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 200),
                  child: ListView.builder(
                    reverse: true,
                    shrinkWrap: true,
                    itemCount: _messages.length,
                    itemBuilder: (context, index) {
                      final (isUser, text) =
                          _messages[_messages.length - 1 - index];
                      return Align(
                        alignment: isUser
                            ? Alignment.centerRight
                            : Alignment.centerLeft,
                        child: Container(
                          margin: const EdgeInsets.symmetric(vertical: 4),
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: isUser
                                ? HobbiesColors.primary
                                : const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            text,
                            style: TextStyle(
                              color: isUser
                                  ? Colors.white
                                  : HobbiesTheme.textDark,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Text(
                    _error!,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: HobbiesTheme.errorColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              TextField(
                key: const Key('hobbies_ai_prompt_field'),
                controller: _controller,
                maxLength: HobbiesAiAssistantSheet.maxPromptCharacters,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText:
                      'Ask about clubs, map places, or hobby ideas (500 max)',
                ),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                key: const Key('hobbies_ai_send_button'),
                onPressed: _sending ? null : _send,
                icon: const Icon(Icons.send_rounded),
                label: Text(_sending ? 'Sending...' : 'Send Prompt'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
