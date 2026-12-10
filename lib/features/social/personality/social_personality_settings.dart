import 'package:flutter/material.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import '../social_http.dart';

class SocialPersonalitySettings extends StatefulWidget {
  const SocialPersonalitySettings({super.key, required this.api});

  final SocialHttp api;

  @override
  State<SocialPersonalitySettings> createState() => _SocialPersonalitySettingsState();
}

class _SocialPersonalitySettingsState extends State<SocialPersonalitySettings> {
  static const labels = {
    'social': ['Reserved', 'Outgoing'],
    'communication': ['Less expressive', 'Expressive'],
    'planning': ['Spontaneous', 'Structured'],
  };
  final Map<String, int?> _partner = {};
  final Map<String, int> _confirmation = {};
  Map<String, Object?>? _data;
  bool _busy = true;
  String? _message;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final data = await widget.api.object(SocialEndpoint.personality);
      final preferences = data['partnerPreferences'] as Map<String, Object?>?;
      if (!mounted) return;
      setState(() {
        _data = data;
        _partner.clear();
        _confirmation.clear();
        for (final key in labels.keys) {
          _partner[key] = preferences?[key] as int?;
        }
        _busy = false;
        _message = null;
      });
    } catch (_) {
      if (mounted) setState(() {
        _busy = false;
        _message = 'Personality settings are unavailable.';
      });
    }
  }

  Future<void> _save({required bool confirm}) async {
    final reference = _data?['questionnaireResponseId'] as String?;
    if (confirm && (reference == null || _confirmation.isEmpty)) return;
    setState(() => _busy = true);
    try {
      await widget.api.object(
        confirm ? SocialEndpoint.confirmPersonality : SocialEndpoint.partnerPreferences,
        body: confirm
            ? {'questionnaireResponseId': reference, ..._confirmation}
            : {for (final key in labels.keys) key: _partner[key]},
      );
      if (mounted) await _load();
    } on HandoffFailure catch (error) {
      if (!mounted) return;
      if (error.statusCode == 409) {
        await _load();
        if (!mounted) return;
      }
      setState(() {
        _busy = false;
        _message = error.statusCode == 409
            ? 'The current questionnaire or matching preferences changed.'
            : 'The change could not be saved.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final data = _data;
    final unresolved = (data?['unresolvedAxes'] as List<Object?>? ?? const [])
        .whereType<String>().map((axis) => axis.toLowerCase()).toSet();
    return Scaffold(
      appBar: AppBar(title: const Text('Personality preferences')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (_message case final message?) Text(message),
          if (data == null && !_busy)
            TextButton(onPressed: _load, child: const Text('Retry')),
          if (data != null) ...[
            if (data['questionnaireVersion'] case final String version)
              Text('Questionnaire version $version'),
            if (data['hasConfirmation'] == true)
              const Text('Personality choices confirmed'),
            for (final entry in labels.entries)
              DropdownButtonFormField<int>(
                key: ValueKey((entry.key, data)),
                initialValue: _partner[entry.key] ?? -1,
                decoration: InputDecoration(labelText: entry.key),
                items: [
                  const DropdownMenuItem(value: -1, child: Text('No preference set')),
                  const DropdownMenuItem(value: 0, child: Text('Either')),
                  DropdownMenuItem(value: 1, child: Text(entry.value[0])),
                  DropdownMenuItem(value: 2, child: Text(entry.value[1])),
                ],
                onChanged: _busy ? null : (value) => _partner[entry.key] = value == -1 ? null : value,
              ),
            TextButton(onPressed: _busy ? null : () => _save(confirm: false),
              child: const Text('Save partner preferences')),
            if (data['questionnaireResponseId'] != null && unresolved.isNotEmpty) ...[
              const Text('Confirm your own unresolved choices'),
              for (final entry in labels.entries.where((axis) => unresolved.contains(axis.key)))
                DropdownButtonFormField<int>(
                  decoration: InputDecoration(labelText: entry.key),
                  items: [
                    DropdownMenuItem(value: 0, child: Text(entry.value[0])),
                    DropdownMenuItem(value: 1, child: Text(entry.value[1])),
                  ],
                  onChanged: _busy ? null : (value) {
                    if (value != null) setState(() => _confirmation[entry.key] = value);
                  },
                ),
              TextButton(onPressed: _busy || _confirmation.isEmpty ? null : () => _save(confirm: true),
                child: const Text('Confirm choices')),
            ],
          ],
        ],
      ),
    );
  }
}
