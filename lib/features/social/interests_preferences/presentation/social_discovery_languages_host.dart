import '../../discovery/presentation/social_discovery_filters_screen.dart';
import '../domain/social_preferences_model.dart';
import 'package:flutter/material.dart';
import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';
import 'social_discovery_languages_screen.dart';

/// Owner-only live binding; a missing snapshot never becomes default preferences.
class SocialDiscoveryLanguagesHost extends StatefulWidget {
  final AndrilApiClient api;
  final SessionController session;
  final VoidCallback authorize;
  final Listenable? authorizationChanges;
  final bool filters;
  final Future<bool> Function(SocialPreferencesModel, int, bool)? onSaveFilters;
  final VoidCallback? onOpenLocation;
  const SocialDiscoveryLanguagesHost({super.key, required this.api,
    required this.session, required this.authorize, this.authorizationChanges,
    this.filters = false, this.onSaveFilters, this.onOpenLocation});
  @override
  State<SocialDiscoveryLanguagesHost> createState() => _LanguagesHostState();
}
class _LanguagesHostState extends State<SocialDiscoveryLanguagesHost> {
  late Future<Map<String, Object?>?> _load;
  late final BackendSession? _owner;
  late final Listenable _changes;
  bool get _authorized {
    try { widget.authorize(); return _owner != null && widget.session.backendSession == _owner; }
    catch (_) { return false; }
  }
  void _authorize() {
    if (!_authorized) throw const HandoffFailure(HandoffIssue.forbidden);
  }
  @override
  void initState() {
    super.initState();
    _owner = widget.session.backendSession;
    _load = _read();
    _changes = Listenable.merge([widget.session, widget.authorizationChanges]);
    _changes.addListener(_changed);
  }
  void _changed() { if (mounted) setState(() {}); }
  Future<Map<String, Object?>?> _read() async {
    _authorize();
    return widget.api.readSocialMatchingPreferences(_owner!, authorizeAccess: _authorize);
  }
  @override
  void dispose() { _changes.removeListener(_changed); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (!_authorized) return const Scaffold(body: Center(child: Text('Social access is unavailable.')));
    return FutureBuilder<Map<String, Object?>?>(future: _load, builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError || (snapshot.data == null && !widget.filters)) {
        return Scaffold(appBar: AppBar(title: const Text('Discovery Languages')),
          body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Saved matching preferences are unavailable. Configure matching preferences before editing languages.'),
            TextButton(onPressed: () => setState(() { _load = _read(); }), child: const Text('Retry')),
          ])));
      }
      if (widget.filters) {
        final saved = snapshot.data;
        final initial = saved == null ? const SocialPreferencesModel.empty() : SocialPreferencesModel(minAge: saved['minAge'] as int,
          maxAge: saved['maxAge'] as int, maxDistanceKm: saved['maxDistanceKm'] as int,
          showMe: saved['showMe'] == 'All' ? 'Everyone' : saved['showMe'] as String,
          languages: (saved['languages'] as List).cast<String>(),
          relationshipGoals: (saved['connectionGoals'] as List).cast<String>());
        return SocialDiscoveryFiltersScreen(initialFilters: initial,
          initialMinimumDistance: saved?['minDistanceKm'] as int? ?? 0,
          initialDiscoverable: saved?['discoverable'] as bool?,
          onOpenLocation: widget.onOpenLocation,
          onSave: (draft, minimum, visible) async {
            _authorize();
            final save = widget.onSaveFilters;
            if (save == null || !await save(draft, minimum, visible)) return false;
            final actual = await _read();
            _authorize();
            return actual != null && actual['discoverable'] == visible && actual['minDistanceKm'] == minimum &&
              actual['minAge'] == draft.minAge && actual['maxAge'] == draft.maxAge &&
              actual['maxDistanceKm'] == draft.maxDistanceKm &&
              actual['showMe'] == (draft.showMe == 'Everyone' ? 'All' : draft.showMe) &&
              (actual['languages'] as List).toSet().length == draft.languages.toSet().length &&
              (actual['languages'] as List).toSet().containsAll(draft.languages) &&
              (actual['connectionGoals'] as List).toSet().length == draft.relationshipGoals.toSet().length &&
              (actual['connectionGoals'] as List).toSet().containsAll(draft.relationshipGoals);
          });
      }
      return SocialDiscoveryLanguagesScreen(
        initialSelectedLanguages: (snapshot.data!['languages'] as List).cast<String>().toSet(),
        onPersist: (selected) async {
          _authorize();
          await widget.api.updateSocialDiscoveryLanguages(_owner!, languages: selected.toList(), authorizeAccess: _authorize);
          final verified = await _read();
          _authorize();
          final saved = (verified?['languages'] as List?)?.cast<String>().toSet();
          return saved != null && saved.length == selected.length && saved.containsAll(selected);
        },
      );
    });
  }
}
