import '../../personality/social_personality_settings.dart';
import 'package:flutter/material.dart';
import 'package:andril_mobile/core/network/api_client/andril_api_client.dart';
import '../../social_http.dart';
import '../domain/social_preferences_model.dart';
import 'social_preferences_screen.dart';

class LiveSocialPreferencesScreen extends StatefulWidget {
  const LiveSocialPreferencesScreen({super.key, required this.api});

  final SocialHttp api;

  @override
  State<LiveSocialPreferencesScreen> createState() => _LiveSocialPreferencesState();
}

class _LiveSocialPreferencesState extends State<LiveSocialPreferencesScreen> {
  static const goals = [
    'Serious Relationship', 'Long-term Partner', 'Life Partner', 'Dating',
    'Friendship', 'Meaningful Connection', 'Companionship', 'Open to Explore',
  ];
  late Future<({List<SocialInterestItem> catalogue, SocialPreferencesModel draft})> _load;
  bool _discoverable = false;

  @override
  void initState() {
    super.initState();
    _load = _fetch();
  }

  Future<({List<SocialInterestItem> catalogue, SocialPreferencesModel draft})> _fetch() async {
    final rows = await widget.api.list(SocialEndpoint.interestsCatalogue);
    final catalogue = rows.map((row) {
      final data = row as Map<String, Object?>;
      return SocialInterestItem(id: data['id'] as String, label: data['displayName'] as String);
    }).toList(growable: false);
    final own = await widget.api.object(SocialEndpoint.interests);
    if (!own.containsKey('interestIds')) throw const FormatException('Invalid interests');
    final ids = (own['interestIds'] as List<Object?>? ?? const []).cast<String>();
    final catalogueIds = catalogue.map((item) => item.id).toSet();
    return (
      catalogue: catalogue,
      draft: SocialPreferencesModel(
        selectedInterests: ids.where(catalogueIds.contains),
        relationshipGoals: const ['Friendship'],
      ),
    );
  }

  Future<bool> _save(SocialPreferencesModel model) async {
    try {
      await widget.api.object(SocialEndpoint.saveInterests,
          body: {'interestIds': model.selectedInterests.toList()});
      await widget.api.object(SocialEndpoint.matchingPreferences, body: {
        'discoverable': _discoverable,
        'showMe': model.showMe == 'Everyone' ? 'All' : model.showMe,
        'minAge': model.minAge,
        'maxAge': model.maxAge,
        'minDistanceKm': 0,
        'maxDistanceKm': model.maxDistanceKm,
        'languages': model.languages,
        'connectionGoals': model.relationshipGoals,
      });
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Widget build(BuildContext context) => FutureBuilder(
    future: _load,
    builder: (context, snapshot) {
      if (!snapshot.hasData) {
        return Scaffold(
          appBar: AppBar(title: const Text('Social preferences')),
          body: Center(
            child: snapshot.hasError
                ? TextButton(
                    onPressed: () => setState(() => _load = _fetch()),
                    child: const Text('Preferences unavailable. Retry'),
                  )
                : const CircularProgressIndicator(),
          ),
        );
      }
      final data = snapshot.data!;
      return SocialPreferencesScreen(
        initialPreferences: data.draft,
        interestCatalog: data.catalogue,
        relationshipGoals: goals,
        allowEmptyInterests: true,
        discoveryControl: Column(children: [
          SwitchListTile(
            title: const Text('Show my profile in Explore'),
            value: _discoverable,
            onChanged: (value) => setState(() => _discoverable = value),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => SocialPersonalitySettings(api: widget.api)),
            ),
            child: const Text('Personality preferences'),
          ),
        ]),
        onSave: _save,
      );
    },
  );
}
