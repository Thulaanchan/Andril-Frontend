import 'package:flutter/material.dart';
import '../group_contracts/live_social_zone_repository.dart';
import '../group_contracts/social_zone.dart';
import '../group_contracts/social_zone_repository.dart';
import 'social_zone_details_screen.dart';
import 'social_zones_viewmodel.dart';

class LiveSocialZoneDetails extends StatefulWidget {
  const LiveSocialZoneDetails({
    super.key, required this.zoneId, required this.repository, required this.viewModel,
  });
  final String zoneId;
  final LiveSocialZoneRepository repository;
  final SocialZonesViewModel viewModel;

  @override
  State<LiveSocialZoneDetails> createState() => _LiveSocialZoneDetailsState();
}

class _LiveSocialZoneDetailsState extends State<LiveSocialZoneDetails> {
  SocialZone? _zone;
  List<String>? _requests;
  bool _busy = true;
  String? _error;
  LiveSocialZoneRepository get _repository => widget.repository;
  String get _id => widget.zoneId;

  @override
  void initState() {
    super.initState();
    _refresh();
  }

  Future<void> _refresh() async {
    final details = await _repository.getZoneDetails(_id);
    if (!mounted) return;
    final zone = details.dataOrNull;
    final requests = zone?.isJoined == true ? await _repository.admissions(_id) : null;
    if (!mounted) return;
    setState(() {
      _zone = zone;
      _requests = requests?.dataOrNull;
      _error = details.failureOrNull?.message;
      _busy = false;
    });
  }

  Future<void> _apply<T>(Future<ZoneResult<T>> Function() action) async {
    setState(() => _busy = true);
    final result = await action();
    if (!mounted) return;
    await _refresh();
    if (!mounted) return;
    if (result.failureOrNull case final failure?) _message(failure.message);
    if (result.isSuccess) await widget.viewModel.loadZones(refresh: true);
  }

  void _message(String text) => ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(text)),
  );

  Future<void> _configure() async {
    final saved = await Navigator.of(context).push<bool>(MaterialPageRoute(
      builder: (_) => LiveSocialZoneEditor(repository: _repository, zoneId: _id),
    ));
    if (mounted && saved == true) {
      await _refresh();
      if (mounted) await widget.viewModel.loadZones(refresh: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final zone = _zone;
    if (zone == null) {
      return Scaffold(appBar: AppBar(title: const Text('Social Zone')),
        body: Center(child: _busy ? const CircularProgressIndicator() :
          TextButton(onPressed: () {
            setState(() => _busy = true);
            _refresh();
          }, child: Text('${_error ?? 'Zone unavailable'} Retry'))));
    }
    final requests = _requests;
    return SocialZoneDetailsScreen(
      zone: zone, viewModel: widget.viewModel,
      membershipSection: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_busy) const LinearProgressIndicator(),
          if (requests != null) ...[
            OutlinedButton(onPressed: _busy ? null : _configure, child: const Text('Manage Zone')),
            Text('Pending join requests', style: Theme.of(context).textTheme.titleMedium),
            if (requests.isEmpty) const Text('No pending join requests.'),
            for (var index = 0; index < requests.length; index++)
              ListTile(
                title: Text('Join request ${index + 1}'),
                trailing: Wrap(children: [
                  TextButton(onPressed: _busy ? null : () => _apply(
                    () => _repository.decide(_id, requests[index], true)),
                    child: const Text('Approve')),
                  TextButton(onPressed: _busy ? null : () => _apply(
                    () => _repository.decide(_id, requests[index], false)),
                    child: const Text('Decline')),
                ]),
              ),
          ] else if (zone.isPending)
            OutlinedButton(onPressed: _busy ? null : () => _apply(() => _repository.cancel(_id)),
              child: const Text('Cancel join request'))
          else if (zone.isJoined)
            OutlinedButton(onPressed: _busy ? null : () => _apply(() => _repository.leaveZone(_id)),
              child: const Text('Leave Zone'))
          else
            FilledButton(onPressed: _busy ? null : () => _apply(() => _repository.joinZone(_id)),
              child: const Text('Request to join')),
        ],
      ),
    );
  }
}

class LiveSocialZoneEditor extends StatefulWidget {
  const LiveSocialZoneEditor({
    super.key, required this.repository, this.zoneId, this.onCreated,
  });
  final LiveSocialZoneRepository repository;
  final String? zoneId;
  final ValueChanged<SocialZone>? onCreated;

  @override
  State<LiveSocialZoneEditor> createState() => _LiveSocialZoneEditorState();
}

class _LiveSocialZoneEditorState extends State<LiveSocialZoneEditor> {
  final _name = TextEditingController();
  final _description = TextEditingController();
  final _form = GlobalKey<FormState>();
  bool _discoverable = false;
  bool _public = false;
  bool _busy = false;
  int? _revision;
  String? _error;
  bool get _editing => widget.zoneId != null;

  @override
  void initState() {
    super.initState();
    if (_editing) _load();
  }

  Future<void> _load() async {
    setState(() { _busy = true; _error = null; });
    final id = widget.zoneId!;
    final access = await widget.repository.admissions(id);
    if (!mounted) return;
    if (!access.isSuccess) {
      setState(() { _busy = false; _error = access.failureOrNull?.message; });
      return;
    }
    try {
      final data = await widget.repository.details(id);
      if (!mounted) return;
      setState(() {
        _name.text = data['name'] as String;
        _description.text = data['description'] as String? ?? '';
        _revision = data['revision'] as int;
        _discoverable = data['isDiscoverable'] as bool;
        _public = data['visibility'] == 'public';
        _busy = false;
      });
    } catch (_) {
      if (mounted) setState(() { _busy = false; _error = 'Unable to load Zone settings.'; });
    }
  }

  Future<void> _save() async {
    if (!(_form.currentState?.validate() ?? false)) return;
    setState(() { _busy = true; _error = null; });
    final result = await widget.repository.save(id: widget.zoneId, revision: _revision,
      name: _name.text.trim(), description: _description.text.trim(),
      isPublic: _public, discoverable: _discoverable);
    if (!mounted) return;
    if (result.dataOrNull case final zone?) {
      if (widget.onCreated case final callback?) {
        callback(zone);
      } else {
        Navigator.of(context).pop(true);
      }
      return;
    }
    setState(() { _busy = false; _error = result.failureOrNull?.message; });
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(_editing ? 'Manage Zone' : 'Create Zone')),
    body: SafeArea(child: Form(
      key: _form,
      child: ListView(padding: const EdgeInsets.all(20), children: [
        if (_busy) const LinearProgressIndicator(),
        if (_error case final error?) Text(error),
        if (_editing && _error != null)
          TextButton(onPressed: _busy ? null : _load, child: const Text('Reload server settings')),
        if (!_editing || _revision != null) ...[
          const Text('The server checks current creation and membership limits.'),
          TextFormField(controller: _name, enabled: !_busy,
            maxLength: 160, decoration: const InputDecoration(labelText: 'Zone name'),
            validator: (name) => name == null || name.trim().isEmpty ? 'Enter a Zone name.' : null),
          TextFormField(controller: _description, enabled: !_busy,
            maxLength: 2000, maxLines: 3, decoration: const InputDecoration(labelText: 'Description')),
          SwitchListTile(title: const Text('Public Zone'), value: _public,
            onChanged: _busy ? null : (value) => setState(() {
              _public = value;
              if (!value) _discoverable = false;
            })),
          SwitchListTile(title: const Text('Show in discovery'), value: _discoverable,
            onChanged: _busy || !_public ? null : (value) => setState(() => _discoverable = value)),
          const Text('Hosts approve join requests.'),
          FilledButton(onPressed: _busy ? null : _save,
            child: Text(_editing ? 'Save settings' : 'Create Zone')),
        ],
      ]),
    )),
  );
}
