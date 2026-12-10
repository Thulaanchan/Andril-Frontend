import 'package:flutter/material.dart';

import '../../../presentation/widgets/andril_hobbies_scaffold.dart';

/// H68 / CF-18: review entry only. No consent or saved-context authority is
/// inferred from an account session or a synthetic preview.
class HobbiesRecommendationPreferencesScreen extends StatelessWidget {
  const HobbiesRecommendationPreferencesScreen({
    super.key,
    required this.onReviewPrivacy,
    required this.onBack,
  });
  final VoidCallback onReviewPrivacy;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) => AndrilHobbiesScaffold(
    title: 'Recommendations preferences',
    onBack: onBack,
    body: ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        const Text('Manage your Hobbies recommendation context.'),
        const SizedBox(height: 16),
        Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.privacy_tip_outlined),
                const SizedBox(height: 12),
                Text(
                  'Consent required',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Conversation-based recommendations may use only explicitly permitted Hobbies context. Other module identities and private content remain separate.',
                ),
                const SizedBox(height: 12),
                const Text(
                  'Context preferences cannot be changed here until this service is available.',
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: onReviewPrivacy,
          icon: const Icon(Icons.shield_outlined),
          label: const Text('Review privacy'),
        ),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: onBack, child: const Text('Back to Hobbies')),
      ],
    ),
  );
}
