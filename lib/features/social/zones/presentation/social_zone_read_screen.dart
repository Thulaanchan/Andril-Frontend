import 'package:flutter/material.dart';

import '../../../../app/themes/social/social_prototype_theme.dart';
import '../group_contracts/social_zone_read_repository.dart';
import 'social_zone_participation_panel.dart';
import 'social_zone_admissions_screen.dart';

/// Live read-only Zone surface; management and participation stay separate.
class SocialZoneReadScreen extends StatefulWidget {
  const SocialZoneReadScreen({
    super.key,
    required this.repository,
    required this.authorizationChanges,
    this.zoneId,
    this.onCreateZone,
    this.onMyZones,
    this.onConfigure,
  });

  final SocialZoneReadRepository repository;
  final Listenable authorizationChanges;
  final String? zoneId;
  final VoidCallback? onCreateZone;
  final VoidCallback? onMyZones;
  final Future<void> Function()? onConfigure;

  @override
  State<SocialZoneReadScreen> createState() => _SocialZoneReadScreenState();
}

class _SocialZoneReadScreenState extends State<SocialZoneReadScreen> {
  final _search = TextEditingController();
  List<SocialZoneCard>? _cards;
  SocialZoneDetails? _details;
  bool _loading = false;
  bool _denied = false;
  String? _error;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.authorizationChanges.addListener(_authorizationChanged);
    _load();
  }

  @override
  void didUpdateWidget(covariant SocialZoneReadScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authorizationChanges != widget.authorizationChanges) {
      oldWidget.authorizationChanges.removeListener(_authorizationChanged);
      widget.authorizationChanges.addListener(_authorizationChanged);
    }
    if (oldWidget.repository != widget.repository ||
        oldWidget.zoneId != widget.zoneId) {
      _generation++;
      _cards = null;
      _details = null;
      _error = null;
      _loading = false;
      _denied = !widget.repository.isCurrent;
      if (!_denied) _load();
    }
  }

  void _authorizationChanged() {
    if (!mounted || _denied || widget.repository.isCurrent) return;
    setState(() {
      _denied = true;
      _generation++;
      _cards = null;
      _details = null;
      _search.clear();
      _error = null;
      _loading = false;
    });
  }

  Future<void> _load() async {
    if (_denied || !widget.repository.isCurrent) return;
    final generation = ++_generation;
    final search = _search.text.trim();
    setState(() {
      _cards = null;
      _details = null;
      _error = null;
      _loading = true;
    });
    try {
      final id = widget.zoneId;
      final cards = id == null ? await widget.repository.discover(search: search) : null;
      final details = id != null ? await widget.repository.details(id) : null;
      if (!mounted || generation != _generation) return;
      if (!widget.repository.isCurrent) {
        _authorizationChanged();
        return;
      }
      setState(() {
        _cards = cards;
        _details = details;
        _loading = false;
      });
    } catch (_) {
      if (!mounted || generation != _generation) return;
      if (!widget.repository.isCurrent) {
        _authorizationChanged();
        return;
      }
      setState(() {
        _error = 'Zone information could not be verified.';
        _loading = false;
      });
    }
  }

  void _open(SocialZoneCard card) {
    if (_denied || !widget.repository.isCurrent) return;
    Navigator.of(context).push<void>(MaterialPageRoute(
      builder: (_) => SocialZoneReadScreen(
        repository: widget.repository,
        authorizationChanges: widget.authorizationChanges,
        zoneId: card.id,
      ),
    ));
  }

  @override
  void dispose() {
    _generation++;
    widget.authorizationChanges.removeListener(_authorizationChanged);
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final details = _details;
    final cards = _cards;
    final authorized = !_denied && widget.repository.isCurrent;
    return Theme(
      data: SocialPrototypeTheme.lightTheme,
      child: Scaffold(
        appBar: AppBar(title: Text(widget.zoneId == null ? 'Social Zones' : 'Zone details'),
          actions: [
            if (authorized && widget.onMyZones != null)
              TextButton(onPressed: widget.onMyZones, child: const Text('My Zones')),
            if (authorized && !_loading)
              IconButton(tooltip: 'Refresh', onPressed: _load, icon: const Icon(Icons.refresh)),
          ],
        ),
        floatingActionButton: authorized && widget.onCreateZone != null
            ? FloatingActionButton(onPressed: widget.onCreateZone,
                tooltip: 'Create Zone', child: const Icon(Icons.add))
            : null,
        body: SafeArea(
          child: !authorized
              ? const Center(child: Text('Social access is unavailable.'))
              : Column(
                  children: [
                    if (widget.zoneId == null)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: TextField(
                          controller: _search, maxLength: 200,
                          textInputAction: TextInputAction.search,
                          onSubmitted: (_) => _load(),
                          decoration: InputDecoration(
                            labelText: 'Search zones',
                            suffixIcon: IconButton(
                              tooltip: 'Search', onPressed: _load,
                              icon: const Icon(Icons.search),
                            ),
                          ),
                        ),
                      ),
                    Expanded(
                      child: _loading
                          ? const Center(child: CircularProgressIndicator())
                          : _error != null
                              ? Center(child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(_error!),
                                    TextButton(onPressed: _load, child: const Text('Retry')),
                                  ],
                                ))
                              : details != null
                                  ? ListView(
                                      padding: const EdgeInsets.all(20),
                                      children: [
                                        Text(details.card.name,
                                            style: Theme.of(context).textTheme.headlineSmall),
                                        Text(details.description ?? 'No description provided.'),
                                        Text('Visibility: ${details.visibility}'),
                                        Text(details.discoverable ? 'Discoverable' : 'Not discoverable'),
                                        SocialZoneParticipationPanel(
                                          key: ValueKey(details.card.id),
                                          repository: widget.repository,
                                          authorizationChanges: widget.authorizationChanges,
                                          zoneId: details.card.id,
                                        ),
                                        const Text('Member roles and counts are not available in this view.'),
                                        OutlinedButton(
                                          key: const Key('open_zone_admissions'),
                                          onPressed: () async {
                                            if (!widget.repository.isCurrent) return;
                                            await Navigator.of(context).push<void>(
                                              MaterialPageRoute(builder: (_) =>
                                                SocialZoneAdmissionsScreen(
                                                  repository: widget.repository,
                                                  authorizationChanges: widget.authorizationChanges,
                                                  zoneId: details.card.id,
                                                )),
                                            );
                                            if (mounted && widget.repository.isCurrent) await _load();
                                          },
                                          child: const Text('Host admission requests'),
                                        ),
                                        if (widget.onConfigure != null)
                                          OutlinedButton(
                                            onPressed: () async {
                                              if (!widget.repository.isCurrent) return;
                                              await widget.onConfigure!();
                                              if (mounted) await _load();
                                            },
                                            child: const Text('Edit Zone configuration'),
                                          ),
                                      ],
                                    )
                                  : cards == null || cards.isEmpty
                                      ? const Center(child: Text('No zones found.'))
                                      : RefreshIndicator(
                                          onRefresh: _load,
                                          child: ListView.builder(
                                            physics: const AlwaysScrollableScrollPhysics(),
                                            itemCount: cards.length,
                                            itemBuilder: (_, index) => ListTile(
                                              key: Key('live_zone_${cards[index].id}'),
                                              title: Text(cards[index].name),
                                              trailing: const Icon(Icons.chevron_right),
                                              onTap: () => _open(cards[index]),
                                            ),
                                          ),
                                        ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
