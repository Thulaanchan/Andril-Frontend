import 'package:flutter/material.dart';

import '../../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../presentation/widgets/andril_hobbies_scaffold.dart';
import '../../domain/entities/hobbies_map_attraction.dart';
import '../../domain/entities/hobbies_map_contribution.dart';
import '../../domain/policies/hobbies_map_contribution_policy.dart';

/// Confirmation screen shown after submitting an Andril Map photo (HOB-03 / H32).
class HobbiesMapUnderReviewScreen extends StatelessWidget {
  final HobbiesMapContribution contribution;
  final HobbiesMapAttraction attraction;
  final VoidCallback? onViewSubmissions;
  final VoidCallback? onReturnToMap;

  const HobbiesMapUnderReviewScreen({
    super.key,
    required this.contribution,
    required this.attraction,
    this.onViewSubmissions,
    this.onReturnToMap,
  });

  @override
  Widget build(BuildContext context) {
    final int expectedPoints = attraction.isFirstExplorerRewardAvailable
        ? HobbiesMapContributionPolicy.combinedFirstExplorerFlightPoints
        : HobbiesMapContributionPolicy.baseApprovalFlightPoints;

    return AndrilHobbiesScaffold(
      title: 'Under Review',
      showWave: true,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 80.0,
                height: 80.0,
                decoration: const BoxDecoration(
                  color: Color(0xFFDCFCE7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.hourglass_top_rounded,
                  size: 40.0,
                  color: Color(0xFF064E3B),
                ),
              ),
              const SizedBox(height: 18.0),
              const Text(
                'Submission Sent for Review',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 21.0,
                  fontWeight: FontWeight.w800,
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 10.0),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 6.0,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF3C7),
                  borderRadius: BorderRadius.circular(16.0),
                ),
                child: const Text(
                  'Status: Pending Moderation Review • 0 FP (Pending)',
                  style: TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFB45309),
                  ),
                ),
              ),
              const SizedBox(height: 14.0),
              Text(
                'Your photo for "${attraction.name}" awaits admin approval. '
                'Expected reward if approved: +$expectedPoints Flight Points.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 13.0,
                  color: HobbiesTheme.textSecondary,
                  height: 1.45,
                ),
              ),
              const SizedBox(height: 22.0),
              if (onViewSubmissions != null)
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    key: const Key('hobbies_map_view_submissions_btn'),
                    onPressed: onViewSubmissions,
                    child: const Text('View My Submissions'),
                  ),
                ),
              if (onReturnToMap != null) ...<Widget>[
                const SizedBox(height: 10.0),
                TextButton(
                  key: const Key('hobbies_map_return_btn'),
                  onPressed: onReturnToMap,
                  child: const Text('Return to Andril Map'),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
