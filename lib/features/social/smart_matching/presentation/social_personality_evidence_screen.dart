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
  final _preferences = <String, int>{};
  final _confirmations = <String, int>{};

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
      _preferences.clear();
      _confirmations.clear();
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
      _preferences.clear();
      _confirmations.clear();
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
        for (final entry in evidence.partnerPreferences?.entries ?? const <MapEntry<String, int?>>[]) {
          final value = entry.value;
          if (value != null) _preferences[entry.key] = value;
        }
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

  Future<void> _write({bool clear = false, bool confirmation = false}) async {
    final evidence = _evidence;
    if (_busy || _invalidated || evidence == null || !widget.repository.isCurrent) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      if (confirmation) {
        await widget.repository.confirm(evidence, Map.of(_confirmations));
      } else {
        await widget.repository.savePreferences(clear
            ? {'social': null, 'communication': null, 'planning': null}
            : Map.of(_preferences));
      }
      if (!mounted || generation != _generation) return;
      if (!widget.repository.isCurrent) {
        _authorizationChanged();
        return;
      }
      _busy = false;
      await _read();
    } catch (_) {
      if (!mounted || generation != _generation) return;
      if (!widget.repository.isCurrent) {
        _authorizationChanged();
        return;
      }
      setState(() {
        _busy = false;
        _evidence = null;
        _preferences.clear();
        _confirmations.clear();
        _message = 'Save could not be confirmed. Refresh current settings before another write.';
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
                      if (evidence != null) ...[
                        const Divider(),
                        const Text('Optional partner preferences (ranking only)'),
                        for (final axis in const ['social', 'communication', 'planning'])
                          Wrap(
                            spacing: 8,
                            children: [
                              Text(axis),
                              for (var value = 0; value < 3; value++)
                                ChoiceChip(
                                  label: Text(_label(axis, value)),
                                  selected: _preferences[axis] == value,
                                  onSelected: (_) => setState(() => _preferences[axis] = value),
                                ),
                            ],
                          ),
                        FilledButton(
                          onPressed: _preferences.length == 3 ? () => _write() : null,
                          child: const Text('Save partner preferences'),
                        ),
                        OutlinedButton(
                          onPressed: () => _write(clear: true),
                          child: const Text('Clear partner preferences'),
                        ),
                        if (evidence.unresolvedAxes.isNotEmpty) ...[
                          const Divider(),
                          const Text('Voluntarily confirm unresolved preferences. You may leave them unanswered.'),
                          for (final axis in evidence.unresolvedAxes)
                            Wrap(
                              spacing: 8,
                              children: [
                                Text(axis),
                                for (var value = 0; value < 2; value++)
                                  ChoiceChip(
                                    label: Text(_label(axis == 'SocialEngagement'
                                        ? 'social' : axis.toLowerCase(), value + 1)),
                                    selected: _confirmations[axis] == value,
                                    onSelected: (selected) => setState(() {
                                      if (selected) {
                                        _confirmations[axis] = value;
                                      } else {
                                        _confirmations.remove(axis);
                                      }
                                    }),
                                  ),
                              ],
                            ),
                          FilledButton(
                            onPressed: _confirmations.isEmpty
                                ? null : () => _write(confirmation: true),
                            child: const Text('Confirm selected preferences'),
                          ),
                        ],
                      ],
                      const Text('Candidate-specific match explanations are not available here yet.'),
                      OutlinedButton(onPressed: _read, child: const Text('Refresh')),
                    ],
                  ),
      ),
    );
  }
}
