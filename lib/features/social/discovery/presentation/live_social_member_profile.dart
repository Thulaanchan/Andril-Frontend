import 'package:flutter/material.dart';
import '../../likes_matches/data/social_relationship_repository.dart';
import '../domain/social_candidate.dart';
import 'social_member_profile_screen.dart';

class LiveSocialMemberProfile extends StatefulWidget {
  const LiveSocialMemberProfile({
    super.key, required this.candidate, required this.repository, required this.onChanged,
  });

  final SocialCandidate candidate;
  final SocialRelationshipRepository repository;
  final Future<void> Function() onChanged;

  @override
  State<LiveSocialMemberProfile> createState() => _LiveSocialMemberProfileState();
}

class _LiveSocialMemberProfileState extends State<LiveSocialMemberProfile> {
  bool _busy = false;
  bool _blocked = false;
  bool _matched = false;
  bool _available = false;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final result = await widget.repository.getRelationshipStatus(targetProfileId: widget.candidate.id);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _available = result.isSuccess;
      _matched = result.data?.hasActiveMatch == true;
      if (!result.isSuccess) _error = result.errorMessage;
    });
  }

  Future<void> _setBlock(bool block) async {
    if (_busy) return;
    final confirmed = await showDialog<bool>(context: context, builder: (context) =>
      AlertDialog(
        title: Text(block ? 'Block this member?' : 'Unblock this member?'),
        content: Text(block
          ? 'Blocking removes any active connection and prevents new interactions.'
          : 'Unblocking allows future eligible interactions. Previous connections stay ended.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true),
            child: Text(block ? 'Block' : 'Unblock')),
        ],
      ),
    );
    if (!mounted || confirmed != true || _busy) return;
    setState(() { _busy = true; _error = null; });
    final result = await widget.repository.setBlock(widget.candidate.id, blocked: block);
    if (!mounted) return;
    if (result.isSuccess) {
      setState(() {
        _blocked = block;
        _matched = false;
        _available = false;
      });
      await widget.onChanged();
      if (!mounted) return;
      if (!block) {
        Navigator.of(context).maybePop();
        return;
      }
    } else {
      setState(() => _error = result.errorMessage ?? 'Could not update the block.');
    }
    if (mounted) setState(() => _busy = false);
  }

  Future<void> _interest(bool positive) async {
    if (_busy || _blocked || _matched || !_available) return;
    setState(() { _busy = true; _error = null; });
    final result = await widget.repository.recordInterest(
      targetProfileId: widget.candidate.id, isPositive: positive,
    );
    if (!mounted) return;
    if (!result.isSuccess || result.data?.success != true) {
      setState(() { _busy = false; _error = result.errorMessage ?? 'Could not save your choice.'; });
      return;
    }
    await widget.onChanged();
    if (!mounted) return;
    await _refresh();
    if (mounted) Navigator.of(context).maybePop();
  }

  @override
  Widget build(BuildContext context) {
    if (_blocked || !_available) {
      return Scaffold(
        appBar: AppBar(title: const Text('Social profile')),
        body: Center(child: _loading ? const CircularProgressIndicator() : Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_blocked ? 'Member blocked.' : 'This profile is unavailable.'),
            if (_error case final error?) Text(error),
            if (_blocked)
              TextButton(onPressed: _busy ? null : () => _setBlock(false), child: const Text('Unblock'))
            else
              TextButton(onPressed: _busy ? null : _refresh, child: const Text('Retry')),
          ],
        )),
      );
    }
    return SocialMemberProfileScreen(
      candidate: widget.candidate,
      onBlock: _busy ? null : () => _setBlock(true),
      onPass: _busy || _matched ? null : () => _interest(false),
      onLike: _busy || _matched ? null : () => _interest(true),
      actionMessage: _error ?? (_matched ? 'Mutual connection' : null),
    );
  }
}
