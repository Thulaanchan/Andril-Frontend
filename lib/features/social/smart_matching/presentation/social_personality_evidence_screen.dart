import 'package:flutter/material.dart';

import '../data/social_personality_evidence_repository.dart';

/// Own personality evidence only. Never manufactures S28 match explanations.
class SocialPersonalityEvidenceScreen extends StatefulWidget {
  const SocialPersonalityEvidenceScreen({
    super.key,
    required this.repository,
    required this.authorizationChanges,
  });

  final SocialPersonalityEvidenceRepository repository;
  final Listenable authorizationChanges;

  @override
  State<SocialPersonalityEvidenceScreen> createState() =>
      _SocialPersonalityEvidenceScreenState();
}

class _SocialPersonalityEvidenceScreenState
    extends State<SocialPersonalityEvidenceScreen> {
  SocialPersonalityEvidence? _evidence;
  bool _busy = false;
  bool _invalidated = false;
  String? _message;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.authorizationChanges.addListener(_authorizationChanged);
    _read();
  }

  void _authorizationChanged() {
    if (!mounted || _invalidated || widget.repository.isCurrent) return;
    setState(() {
      _invalidated = true;
      _generation++;
      _evidence = null;
      _busy = false;
      _message = null;
    });
  }

  Future<void> _read() async {
    if (_busy || _invalidated || !widget.repository.isCurrent) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _evidence = null;
      _message = null;
    });
    try {
      final evidence = await widget.repository.read();
      if (!mounted || generation != _generation) return;
      if (!widget.repository.isCurrent) {
        _authorizationChanged();
        return;
      }
      setState(() {
        _busy = false;
        _evidence = evidence;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      if (!widget.repository.isCurrent) {
        _authorizationChanged();
        return;
      }
      setState(() {
        _busy = false;
        _message = 'Personality matching settings could not be verified.';
      });
    }
  }

  @override
  void dispose() {
    _generation++;
    widget.authorizationChanges.removeListener(_authorizationChanged);
    super.dispose();
  }

  String _label(String axis, int? value) {
    const labels = {
      'social': ['Either', 'Reserved', 'Outgoing'],
      'communication': ['Either', 'Less expressive', 'Expressive'],
      'planning': ['Either', 'Spontaneous', 'Structured'],
    };
    return value == null ? 'Not set' : labels[axis]![value];
  }

  @override
  Widget build(BuildContext context) {
    final evidence = _evidence;
    return Scaffold(
      appBar: AppBar(title: const Text('Your personality matching settings')),
      body: SafeArea(
        child: _invalidated || !widget.repository.isCurrent
            ? const Center(child: Text('Social access is unavailable.'))
            : _busy
                ? const Center(child: CircularProgressIndicator())
                : ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      const Text('Private matching evidence. This is not a compatibility score or a psychological diagnosis.'),
                      if (_message != null) Text(_message!),
                      if (evidence != null) ...[
                        ListTile(
                          title: const Text('Completed questionnaire'),
                          subtitle: Text(evidence.hasCompletedQuestionnaire
                              ? 'Available' : 'Not available'),
                        ),
                        ListTile(
                          title: const Text('Confirmation'),
                          subtitle: Text(evidence.hasConfirmation
                              ? 'Recorded' : 'Not recorded'),
                        ),
                        if (evidence.unresolvedAxes.isNotEmpty)
                          ListTile(
                            title: const Text('Unresolved preferences'),
                            subtitle: Text(evidence.unresolvedAxes.map((axis) =>
                                axis == 'SocialEngagement' ? 'Social engagement' : axis).join(', ')),
                          ),
                        if (evidence.partnerPreferences == null)
                          const ListTile(
                            title: Text('Partner preferences'),
                            subtitle: Text('Not set'),
                          )
                        else
                          for (final axis in const ['social', 'communication', 'planning'])
                            ListTile(
                              title: Text(axis == 'social' ? 'Social engagement'
                                  : axis == 'communication' ? 'Communication' : 'Planning'),
                              subtitle: Text(_label(axis, evidence.partnerPreferences![axis])),
                            ),
                      ],
                      const Text('Editing and candidate-specific match explanations are not available here yet.'),
                      OutlinedButton(onPressed: _read, child: const Text('Refresh')),
                    ],
                  ),
      ),
    );
  }
}
