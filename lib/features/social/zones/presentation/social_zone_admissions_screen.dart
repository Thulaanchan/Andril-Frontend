import 'package:flutter/material.dart';

import '../../../../app/themes/social/social_prototype_theme.dart';
import '../../../../core/network/api_client/andril_api_client.dart';
import '../group_contracts/social_zone_read_repository.dart';

/// Explicit host admission surface. No applicant identity or general role
/// authority is inferred from the opaque request projection.
class SocialZoneAdmissionsScreen extends StatefulWidget {
  const SocialZoneAdmissionsScreen({
    super.key,
    required this.repository,
    required this.authorizationChanges,
    required this.zoneId,
  });

  final SocialZoneReadRepository repository;
  final Listenable authorizationChanges;
  final String zoneId;

  @override
  State<SocialZoneAdmissionsScreen> createState() => _SocialZoneAdmissionsScreenState();
}

class _SocialZoneAdmissionsScreenState extends State<SocialZoneAdmissionsScreen> {
  List<SocialZonePendingAdmission>? _requests;
  bool _busy = false;
  bool _invalidated = false;
  int _generation = 0;
  String? _message;

  @override
  void initState() {
    super.initState();
    widget.authorizationChanges.addListener(_checkAuthorization);
    _refresh();
  }

  void _checkAuthorization() {
    if (!mounted || _invalidated || widget.repository.isCurrent) return;
    setState(() {
      _invalidated = true;
      _generation++;
      _requests = null;
      _busy = false;
      _message = null;
    });
  }

  bool _accept(int generation) {
    if (!mounted || generation != _generation) return false;
    if (!widget.repository.isCurrent) {
      _checkAuthorization();
      return false;
    }
    return true;
  }

  Future<void> _refresh({String? message}) async {
    if (_busy || _invalidated || !widget.repository.isCurrent) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _requests = null;
      _message = message;
    });
    try {
      final requests = await widget.repository.pendingAdmissions(widget.zoneId);
      if (!_accept(generation)) return;
      setState(() {
        _requests = requests;
        _busy = false;
      });
    } on HandoffFailure catch (error) {
      if (!_accept(generation)) return;
      setState(() {
        _busy = false;
        _message = error.issue == HandoffIssue.forbidden
            ? 'Host admission access was denied.'
            : 'Pending requests could not be verified.';
      });
    } catch (_) {
      if (!_accept(generation)) return;
      setState(() {
        _busy = false;
        _message = 'Pending requests could not be verified.';
      });
    }
  }

  Future<void> _decide(SocialZonePendingAdmission request, bool approve) async {
    if (_busy || _invalidated || !widget.repository.isCurrent ||
        _requests?.contains(request) != true) return;
    final generation = _generation;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(approve ? 'Approve join request?' : 'Reject join request?'),
        content: const Text('This action applies only to the selected server request. The applicant identity is not provided by this service.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true),
              child: Text(approve ? 'Approve' : 'Reject')),
        ],
      ),
    );
    if (confirmed != true || !_accept(generation) || _busy ||
        _requests?.contains(request) != true) return;
    final writeGeneration = ++_generation;
    setState(() {
      _busy = true;
      _requests = null;
      _message = null;
    });
    try {
      await widget.repository.decideAdmission(widget.zoneId, request.requestId,
          approve: approve);
      if (!_accept(writeGeneration)) return;
      _busy = false;
      await _refresh(message: approve ? 'Approval confirmed.' : 'Rejection confirmed.');
    } catch (_) {
      if (!_accept(writeGeneration)) return;
      setState(() {
        _busy = false;
        _message = 'Decision could not be confirmed. Refresh pending requests before another action.';
      });
    }
  }

  @override
  void dispose() {
    _generation++;
    widget.authorizationChanges.removeListener(_checkAuthorization);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final requests = _requests;
    return Theme(
      data: SocialPrototypeTheme.lightTheme,
      child: Scaffold(
        appBar: AppBar(title: const Text('Zone admission requests')),
        body: SafeArea(
          child: _invalidated || !widget.repository.isCurrent
              ? const Center(child: Text('Social access is unavailable.'))
              : ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    const Text('Only authorized hosts can read and decide pending requests. Applicant identities, roles and profiles are not returned.'),
                    if (_busy) const LinearProgressIndicator(),
                    if (_message != null)
                      Semantics(liveRegion: true, child: Text(_message!)),
                    if (requests != null) ...[
                      if (requests.isEmpty) const Text('No pending requests returned.'),
                      for (var index = 0; index < requests.length; index++)
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Pending request ${index + 1}'),
                                Text('Submitted: ${requests[index].requestedAtUtc.toIso8601String()}'),
                                Wrap(
                                  spacing: 8,
                                  children: [
                                    OutlinedButton(
                                      onPressed: () => _decide(requests[index], false),
                                      child: const Text('Reject'),
                                    ),
                                    FilledButton(
                                      onPressed: () => _decide(requests[index], true),
                                      child: const Text('Approve'),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                      if (requests.length == 25)
                        const Text('Showing up to 25 requests. Refresh after decisions to load additional requests.'),
                    ],
                    OutlinedButton(
                      onPressed: _busy ? null : () => _refresh(),
                      child: const Text('Refresh pending requests'),
                    ),
                    const Text('Member role assignment and content moderation are not available through this contract.'),
                  ],
                ),
        ),
      ),
    );
  }
}
