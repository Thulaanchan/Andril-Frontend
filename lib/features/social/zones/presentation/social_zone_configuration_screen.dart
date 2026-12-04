import 'package:flutter/material.dart';

import '../../../../app/themes/social/social_prototype_theme.dart';
import '../../../../core/network/api_client/andril_api_client.dart';
import '../group_contracts/social_zone_read_repository.dart';

/// Contract-backed create/configure. No inferred host privileges, entitlement
/// estimates, or unsupported prototype fields are submitted.
class SocialZoneConfigurationScreen extends StatefulWidget {
  const SocialZoneConfigurationScreen({
    super.key,
    required this.repository,
    required this.authorizationChanges,
    this.zoneId,
    this.hasHostAuthority,
  });

  final SocialZoneReadRepository repository;
  final Listenable authorizationChanges;
  final String? zoneId;
  final bool Function()? hasHostAuthority;

  @override
  State<SocialZoneConfigurationScreen> createState() =>
      _SocialZoneConfigurationScreenState();
}

class _SocialZoneConfigurationScreenState
    extends State<SocialZoneConfigurationScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _description = TextEditingController();
  SocialZoneDetails? _current;
  bool? _discoverable;
  String _visibility = 'private';
  bool _busy = false;
  bool _denied = false;
  bool _writeLocked = false;
  String? _message;
  int _generation = 0;

  bool get _editing => widget.zoneId != null;
  bool get _authorized => widget.repository.isCurrent &&
      (!_editing || widget.hasHostAuthority?.call() == true);

  @override
  void initState() {
    super.initState();
    widget.authorizationChanges.addListener(_checkAuthorization);
    if (_editing) _reload();
  }

  void _checkAuthorization() {
    if (!mounted || _denied || _authorized) return;
    setState(() {
      _denied = true;
      _generation++;
      _name.clear();
      _description.clear();
      _current = null;
      _discoverable = null;
      _message = null;
      _busy = false;
    });
  }

  bool _accept(int generation) {
    if (!mounted || generation != _generation) return false;
    if (!_authorized) {
      _checkAuthorization();
      return false;
    }
    return true;
  }

  Future<void> _reload() async {
    if (!_editing || _busy || _denied || !_authorized) return;
    final generation = ++_generation;
    setState(() {
      _busy = true;
      _current = null;
      _name.clear();
      _description.clear();
      _discoverable = null;
      _message = null;
      _writeLocked = true;
    });
    try {
      final value = await widget.repository.details(widget.zoneId!);
      if (!_accept(generation)) return;
      setState(() {
        _current = value;
        _name.text = value.card.name;
        _description.text = value.description ?? '';
        _discoverable = value.discoverable;
        _visibility = value.visibility;
        _writeLocked = false;
        _busy = false;
      });
    } catch (_) {
      if (!_accept(generation)) return;
      setState(() {
        _busy = false;
        _message = 'Current Zone configuration could not be verified.';
      });
    }
  }

  Future<void> _save() async {
    if (_busy || _writeLocked || _denied || !_authorized ||
        _discoverable == null || (_editing && _current == null) ||
        _form.currentState?.validate() != true) return;
    final generation = ++_generation;
    final name = _name.text.trim();
    final desc = _description.text.trim();
    final description = desc.isEmpty ? null : desc;
    final discoverable = _discoverable!;
    final visibility = _visibility;
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      final saved = _editing
          ? await widget.repository.configure(
              current: _current!, name: name, description: description,
              discoverable: discoverable, visibility: visibility,
              hasHostAuthority: () => mounted && !_denied &&
                  widget.hasHostAuthority?.call() == true,
            )
          : await widget.repository.create(
              name: name, description: description,
              discoverable: discoverable, visibility: visibility,
            );
      if (!_accept(generation)) return;
      setState(() {
        _current = saved;
        _busy = false;
        _writeLocked = true;
        _name.text = saved.card.name;
        _description.text = saved.description ?? '';
        _discoverable = saved.discoverable;
        _visibility = saved.visibility;
        _message = _editing ? 'Zone configuration saved.' : 'Zone created.';
      });
    } on HandoffFailure catch (error) {
      if (!_accept(generation)) return;
      setState(() {
        _busy = false;
        // Unknown commit standing must never silently replay creation.
        _writeLocked = true;
        _message = error.statusCode == 409
            ? (_editing
                ? 'Configuration conflicts with current server state. Reload before editing.'
                : 'Creation was rejected by a server limit or conflict. Check your Zones before retrying.')
            : error.issue == HandoffIssue.forbidden
                ? 'The server denied this operation.'
                : 'The operation could not be confirmed. Check server state before trying again.';
      });
    } catch (_) {
      if (!_accept(generation)) return;
      setState(() {
        _busy = false;
        _writeLocked = true;
        _message = 'The operation could not be confirmed. Check server state before trying again.';
      });
    }
  }

  @override
  void dispose() {
    _generation++;
    widget.authorizationChanges.removeListener(_checkAuthorization);
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = !_busy && !_writeLocked &&
        (!_editing || _current != null);
    return Theme(
      data: SocialPrototypeTheme.lightTheme,
      child: Scaffold(
        appBar: AppBar(title: Text(_editing ? 'Zone configuration' : 'Create New Zone')),
        body: SafeArea(
          child: _denied || !_authorized
              ? const Center(child: Text('Zone access is unavailable.'))
              : Form(
                  key: _form,
                  child: ListView(
                    padding: const EdgeInsets.all(20),
                    children: [
                      if (_busy) const LinearProgressIndicator(),
                      if (_message != null)
                        Semantics(liveRegion: true, child: Text(_message!)),
                      const Text('Only server-supported Zone settings are available. Creation limits and host permissions are checked by the server.'),
                      const SizedBox(height: 12),
                      TextFormField(
                        key: const Key('zone_live_name'),
                        controller: _name, enabled: enabled, maxLength: 160,
                        decoration: const InputDecoration(labelText: 'Zone name'),
                        validator: (value) => value == null || value.trim().isEmpty ||
                            value.trim().length > 160 ? 'Enter a valid Zone name.' : null,
                      ),
                      TextFormField(
                        key: const Key('zone_live_description'),
                        controller: _description, enabled: enabled,
                        maxLength: 2000, maxLines: 4,
                        decoration: const InputDecoration(labelText: 'Description (optional)'),
                        validator: (value) => (value?.trim().length ?? 0) > 2000
                            ? 'Description is too long.' : null,
                      ),
                      const Text('Discoverability'),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final choice in [true, false])
                            ChoiceChip(
                              label: Text(choice ? 'Discoverable' : 'Not discoverable'),
                              selected: _discoverable == choice,
                              onSelected: enabled
                                  ? (_) => setState(() => _discoverable = choice) : null,
                            ),
                        ],
                      ),
                      const Text('Visibility'),
                      Wrap(
                        spacing: 8,
                        children: [
                          for (final choice in ['private', 'public'])
                            ChoiceChip(
                              label: Text(choice == 'private' ? 'Private' : 'Public'),
                              selected: _visibility == choice,
                              onSelected: enabled
                                  ? (_) => setState(() => _visibility = choice) : null,
                            ),
                        ],
                      ),
                      const Text('Categories, tags, guidelines and join-approval options are not available in this contract.'),
                      const SizedBox(height: 16),
                      FilledButton(
                        key: const Key('zone_live_save'),
                        onPressed: enabled && _discoverable != null ? _save : null,
                        child: Text(_editing ? 'Save configuration' : 'Create Zone'),
                      ),
                      if (_editing)
                        OutlinedButton(
                          onPressed: _busy ? null : _reload,
                          child: const Text('Reload current settings'),
                        ),
                      if (_writeLocked && !_busy && !_editing)
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).maybePop(),
                          child: const Text('Return to Zones'),
                        ),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}
