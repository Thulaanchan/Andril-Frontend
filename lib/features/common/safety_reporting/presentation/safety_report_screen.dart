import 'package:flutter/material.dart';

import '../../chat/domain/module_config.dart';

@immutable
class SafetyReportDraft {
  final AndrilModuleType module;
  final String targetId;
  final String reason;
  final String details;

  const SafetyReportDraft({
    required this.module,
    required this.targetId,
    required this.reason,
    required this.details,
  });
}

/// Common report form. Submission and blocking require explicit positive
/// results from an authorized module-scoped moderation service.
class SafetyReportScreen extends StatefulWidget {
  final AndrilModuleType module;
  final String targetId;
  final String targetLabel;
  final Future<bool> Function(SafetyReportDraft)? onSubmit;
  final Future<bool> Function(String targetId)? onBlock;

  const SafetyReportScreen({
    super.key,
    required this.module,
    required this.targetId,
    required this.targetLabel,
    this.onSubmit,
    this.onBlock,
  });

  @override
  State<SafetyReportScreen> createState() => _SafetyReportScreenState();
}

class _SafetyReportScreenState extends State<SafetyReportScreen> {
  static const reasons = [
    'Spam or scam',
    'Inappropriate content',
    'Harassment or hate speech',
    'Impersonation',
    'Other',
  ];

  final _details = TextEditingController();
  String? _reason;
  String? _message;
  bool _busy = false;
  bool _submitted = false;

  @override
  void didUpdateWidget(covariant SafetyReportScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.targetId != widget.targetId ||
        oldWidget.module != widget.module) {
      _reason = null;
      _details.clear();
      _message = null;
      _submitted = false;
    }
  }

  @override
  void dispose() {
    _details.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_busy || _submitted) return;
    if (_reason == null) {
      setState(() => _message = 'Select a reason for reporting.');
      return;
    }
    if (widget.targetId.trim().isEmpty || widget.onSubmit == null) {
      setState(() => _message = 'Report submission is currently unavailable.');
      return;
    }
    final target = widget.targetId;
    final module = widget.module;
    setState(() {
      _busy = true;
      _message = null;
    });
    bool accepted = false;
    try {
      accepted = await widget.onSubmit!(SafetyReportDraft(
        module: module,
        targetId: target,
        reason: _reason!,
        details: _details.text.trim(),
      ));
    } catch (_) {
      accepted = false;
    }
    if (!mounted || target != widget.targetId || module != widget.module)
      return;
    setState(() {
      _busy = false;
      _submitted = accepted;
      _message = accepted
          ? 'Report submitted for review.'
          : 'Report could not be submitted. Please retry.';
    });
  }

  Future<void> _block() async {
    if (_busy || widget.onBlock == null || widget.targetId.trim().isEmpty)
      return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Block ${widget.targetLabel}?'),
        content:
            const Text('Blocking this member requires server confirmation.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Block')),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    final target = widget.targetId;
    final module = widget.module;
    setState(() {
      _busy = true;
      _message = null;
    });
    bool blocked = false;
    try {
      blocked = await widget.onBlock!(target);
    } catch (_) {
      blocked = false;
    }
    if (!mounted || target != widget.targetId || module != widget.module)
      return;
    setState(() {
      _busy = false;
      _message = blocked ? 'Member blocked.' : 'Member could not be blocked.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final validTarget = widget.targetId.trim().isNotEmpty;
    final moduleName = widget.module.name;
    return Scaffold(
      appBar: AppBar(title: const Text('Report Member')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('Report ${widget.targetLabel}',
                  style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 6),
              Text('This report stays within your $moduleName profile.'),
              const SizedBox(height: 22),
              DropdownButtonFormField<String>(
                key: const Key('safety_report_reason'),
                initialValue: _reason,
                decoration: const InputDecoration(
                    labelText: 'Reason', border: OutlineInputBorder()),
                items: [
                  for (final reason in reasons)
                    DropdownMenuItem(value: reason, child: Text(reason))
                ],
                onChanged: _submitted || _busy
                    ? null
                    : (value) => setState(() {
                          _reason = value;
                          _message = null;
                        }),
              ),
              const SizedBox(height: 16),
              TextField(
                key: const Key('safety_report_details'),
                controller: _details,
                maxLength: 1000,
                maxLines: 5,
                enabled: !_submitted && !_busy,
                decoration: const InputDecoration(
                  labelText: 'Optional context',
                  hintText: 'Describe what happened',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              const ListTile(
                leading: Icon(Icons.verified_user_outlined),
                title: Text('Protected by purpose'),
                subtitle: Text(
                    'Report details are available only to authorized reviewers.'),
              ),
              if (widget.onSubmit == null || !validTarget)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: Text('Report submission is currently unavailable.',
                      key: Key('safety_report_unavailable')),
                ),
              if (_message != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child:
                      Text(_message!, key: const Key('safety_report_status')),
                ),
              FilledButton(
                key: const Key('safety_report_submit'),
                onPressed: _busy ||
                        _submitted ||
                        !validTarget ||
                        widget.onSubmit == null
                    ? null
                    : _submit,
                child: Text(_busy ? 'Submitting…' : 'Submit Report'),
              ),
              if (widget.onBlock != null && validTarget) ...[
                const SizedBox(height: 10),
                OutlinedButton(
                  key: const Key('safety_report_block'),
                  onPressed: _busy ? null : _block,
                  child: const Text('Block Member'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
