import 'package:flutter/material.dart';

import '../../../../../app/themes/hobbies/hobbies_theme.dart';

/// Celebration modal displaying a server-approved Flight Points award (HOB-04 / H70).
class HobbiesFlightPointsRewardModal extends StatelessWidget {
  final int pointsAwarded;
  final bool isFirstExplorer;
  final String attractionName;

  const HobbiesFlightPointsRewardModal({
    super.key,
    required this.pointsAwarded,
    required this.isFirstExplorer,
    required this.attractionName,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      key: const Key('hobbies_fp_reward_modal'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(22.0)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72.0,
              height: 72.0,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: <Color>[Color(0xFFFBBF24), Color(0xFFD97706)],
                ),
              ),
              child: Icon(
                isFirstExplorer
                    ? Icons.emoji_events_rounded
                    : Icons.flight_takeoff_rounded,
                size: 36.0,
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 16.0),
            Text(
              isFirstExplorer ? 'First Explorer Milestone!' : 'Photo Approved!',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 20.0,
                fontWeight: FontWeight.w800,
                color: HobbiesTheme.textDark,
              ),
            ),
            const SizedBox(height: 8.0),
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 14.0,
                vertical: 6.0,
              ),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(18.0),
              ),
              child: Text(
                '+$pointsAwarded Flight Points',
                style: const TextStyle(
                  fontSize: 17.0,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF064E3B),
                ),
              ),
            ),
            const SizedBox(height: 12.0),
            Text(
              isFirstExplorer
                  ? 'Your contribution at "$attractionName" was approved (+5 FP base + +10 FP First Explorer bonus).'
                  : 'Your photo at "$attractionName" was approved and credited +$pointsAwarded Flight Points.',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 13.0,
                color: HobbiesTheme.textSecondary,
                height: 1.45,
              ),
            ),
            const SizedBox(height: 20.0),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('Done'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
