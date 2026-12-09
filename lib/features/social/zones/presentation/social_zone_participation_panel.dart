import 'package:flutter/material.dart';

import '../../../../core/network/api_client/andril_api_client.dart';
import '../group_contracts/social_zone_read_repository.dart';

/// Only the caller's server-reported membership state is displayed.
/// Neither a successful join request nor member status grants host/chat authority.
class SocialZoneParticipationPanel extends StatefulWidget {
  const SocialZoneParticipationPanel({
    super.key,
    required this.repository,
    required this.authorizationChanges,
    required this.zoneId,
  });
  final SocialZoneReadRepository repository;
  final Listenable authorizationChanges;
  final String zoneId;

  @override
  State<SocialZoneParticipationPanel> createState() =>
      _SocialZoneParticipationPanelState();
}

class _SocialZoneParticipationPanelState extends State<SocialZoneParticipationPanel> {
  SocialZoneParticipation? _standing;
  bool _busy = false;
  bool _denied = false;
  bool _removed = false;
  int _generation = 0;
  String? _message;

  @override
  void initState() {
    super.initState();
    widget.authorizationChanges.addListener(_check);
    _refresh();
  }

  @override
  void didUpdateWidget(covariant SocialZoneParticipationPanel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authorizationChanges != widget.authorizationChanges) {
      oldWidget.authorizationChanges.removeListener(_check);
      widget.authorizationChanges.addListener(_check);
    }
    if (oldWidget.repository != widget.repository || oldWidget.zoneId != widget.zoneId) {
      _generation++;
      _standing = null;
      _busy = false;
      _removed = false;
      _message = null;
      _denied = !widget.repository.isCurrent;
      if (!_denied) _refresh();
    }
  }

  void _check() {
    if (!mounted || _denied || widget.repository.isCurrent) return;
    setState(() {
      _denied = true;
      _generation++;
      _standing = null;
      _busy = false;
      _removed = false;
      _message = null;
    });
  }

  bool _accept(int generation) {
    if (!mounted || generation != _generation) return false;
    if (!widget.repository.isCurrent) {
      _check();
      return false;
    }
    return true;
  }

  Future<void> _refresh({String? message}) async {
    if (_busy || _denied || _removed || !widget.repository.isCurrent) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _standing = null;
      _message = message;
    });
    try {
      final value = await widget.repository.participation(widget.zoneId);
      if (!_accept(generation)) return;
      setState(() {
        _standing = value;
        _busy = false;
      });
    } catch (_) {
      if (!_accept(generation)) return;
      setState(() {
        _busy = false;
        _message = message == null
            ? 'Participation could not be verified.'
            : '$message Current participation could not be verified.';
      });
    }
  }

  Future<void> _change(SocialZoneParticipationOperation operation) async {
    if (_busy || _denied || _removed || _standing == null ||
        !widget.repository.isCurrent) return;
    if (operation == SocialZoneParticipationOperation.leave) {
      final confirm = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Leave Zone?'),
          content: const Text('Leaving removes your membership. If you are the last member, the server may remove the Zone.'),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context, false),
                child: const Text('Cancel')),
            TextButton(onPressed: () => Navigator.pop(context, true),
                child: const Text('Leave')),
          ],
        ),
      );
      if (!mounted || confirm != true || _busy || _denied ||
          !widget.repository.isCurrent || _standing != SocialZoneParticipation.member) return;
    }
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _standing = null;
      _message = null;
    });
    try {
      final result = await widget.repository.changeParticipation(widget.zoneId, operation);
      if (!_accept(generation)) return;
      if (result.entityRemoved) {
        setState(() {
          _busy = false;
          _removed = true;
          _message = 'Departure confirmed. The server reports that this Zone was removed.';
        });
        return;
      }
      _busy = false;
      await _refresh(message: 'Operation confirmed by the server.');
    } catch (_) {
      if (!_accept(generation)) return;
      setState(() {
        _busy = false;
        _message = 'Operation could not be confirmed. Refresh before attempting another change.';
      });
    }
  }

  @override
  void dispose() {
    _generation++;
    widget.authorizationChanges.removeListener(_check);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_denied || !widget.repository.isCurrent) {
      return const Text('Participation access is unavailable.');
    }
    final standing = _standing;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(),
        const Text('Your participation'),
        if (_busy) const LinearProgressIndicator(),
        if (_message != null)
          Semantics(liveRegion: true, child: Text(_message!)),
        if (!_busy && !_removed) ...[
          Text(switch (standing) {
            SocialZoneParticipation.none => 'Not a member',
            SocialZoneParticipation.member => 'Member',
            SocialZoneParticipation.pending => 'Join request pending',
            null => 'Membership status unavailable',
          }),
          if (standing != null)
            OutlinedButton(
              onPressed: () => _change(switch (standing) {
                SocialZoneParticipation.none => SocialZoneParticipationOperation.requestJoin,
                SocialZoneParticipation.pending => SocialZoneParticipationOperation.cancelJoin,
                SocialZoneParticipation.member => SocialZoneParticipationOperation.leave,
              }),
              child: Text(switch (standing) {
                SocialZoneParticipation.none => 'Request to join',
                SocialZoneParticipation.pending => 'Cancel join request',
                SocialZoneParticipation.member => 'Leave Zone',
              }),
            ),
          TextButton(onPressed: () => _refresh(), child: const Text('Refresh participation')),
        ],
      ],
    );
  }
}
