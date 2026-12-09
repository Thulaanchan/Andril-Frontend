import 'package:flutter/material.dart';
import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';
import 'social_discovery_languages_screen.dart';

/// Owner-only live binding; a missing snapshot never becomes default preferences.
class SocialDiscoveryLanguagesHost extends StatefulWidget {
  final AndrilApiClient api;
  final SessionController session;
  final VoidCallback authorize;
  const SocialDiscoveryLanguagesHost({super.key, required this.api,
    required this.session, required this.authorize});
  @override
  State<SocialDiscoveryLanguagesHost> createState() => _LanguagesHostState();
}
class _LanguagesHostState extends State<SocialDiscoveryLanguagesHost> {
  late Future<Map<String, Object?>?> _load;
  late final BackendSession? _owner;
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
    widget.session.addListener(_changed);
  }
  void _changed() { if (mounted) setState(() {}); }
  Future<Map<String, Object?>?> _read() async {
    _authorize();
    return widget.api.readSocialMatchingPreferences(_owner!, authorizeAccess: _authorize);
  }
  @override
  void dispose() { widget.session.removeListener(_changed); super.dispose(); }
  @override
  Widget build(BuildContext context) {
    if (!_authorized) return const Scaffold(body: Center(child: Text('Social access is unavailable.')));
    return FutureBuilder<Map<String, Object?>?>(future: _load, builder: (context, snapshot) {
      if (snapshot.connectionState != ConnectionState.done) {
        return const Scaffold(body: Center(child: CircularProgressIndicator()));
      }
      if (snapshot.hasError || snapshot.data == null) {
        return Scaffold(appBar: AppBar(title: const Text('Discovery Languages')),
          body: Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Saved matching preferences are unavailable. Configure matching preferences before editing languages.'),
            TextButton(onPressed: () => setState(() { _load = _read(); }), child: const Text('Retry')),
          ])));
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
