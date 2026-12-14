import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../domain/entities/hobbies_map_contribution.dart';
import '../../domain/policies/hobbies_map_contribution_policy.dart';

/// Dialog displayed when the contributor is outside the 100m proximity boundary (H75 / MAP-02).
class HobbiesMapOutsideProximityDialog extends StatelessWidget {
  final double distanceMeters;
  final String attractionName;

  const HobbiesMapOutsideProximityDialog({
    super.key,
    required this.distanceMeters,
    required this.attractionName,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('hobbies_map_outside_proximity_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      title: const Row(
        children: <Widget>[
          Icon(Icons.location_off_rounded, color: Color(0xFFB45309)),
          SizedBox(width: 8.0),
          Expanded(
            child: Text(
              'Move Closer to Capture',
              style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: Text(
        'You are currently ${distanceMeters.round()}m away from "$attractionName". '
        'Contributions require being within ${HobbiesMapContributionPolicy.maxProximityMeters.toInt()}m of the place.',
        style: const TextStyle(
          fontSize: 13.0,
          color: HobbiesTheme.textSecondary,
          height: 1.45,
        ),
      ),
      actions: <Widget>[
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Return to Place'),
        ),
      ],
    );
  }
}

/// Dialog displayed when GPS accuracy exceeds the 30m threshold (H76 / MAP-03).
class HobbiesMapGpsAccuracyDialog extends StatelessWidget {
  final double currentAccuracyMeters;
  final VoidCallback? onRetry;

  const HobbiesMapGpsAccuracyDialog({
    super.key,
    required this.currentAccuracyMeters,
    this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('hobbies_map_gps_accuracy_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      title: const Row(
        children: <Widget>[
          Icon(Icons.gps_not_fixed_rounded, color: HobbiesTheme.errorColor),
          SizedBox(width: 8.0),
          Expanded(
            child: Text(
              'Low GPS Accuracy',
              style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: Text(
        'Your device reported ±${currentAccuracyMeters.round()}m GPS accuracy. '
        'Please move to an open area so accuracy is ≤ ${HobbiesMapContributionPolicy.maxGpsAccuracyMeters.toInt()}m.',
        style: const TextStyle(
          fontSize: 13.0,
          color: HobbiesTheme.textSecondary,
          height: 1.45,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        if (onRetry != null)
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              onRetry!();
            },
            child: const Text('Retry GPS'),
          ),
      ],
    );
  }
}

/// Dialog displayed when the 120-second capture session expires (H77 / LOC-03).
class HobbiesMapSessionExpiredDialog extends StatelessWidget {
  final VoidCallback? onRestart;

  const HobbiesMapSessionExpiredDialog({super.key, this.onRestart});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('hobbies_map_session_expired_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      title: const Row(
        children: <Widget>[
          Icon(Icons.timer_off_rounded, color: Color(0xFFB45309)),
          SizedBox(width: 8.0),
          Expanded(
            child: Text(
              'Capture Window Expired',
              style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: const Text(
        'Your 2-minute (120s) live camera capture window elapsed. '
        'Start a fresh capture session to submit an authentic photo.',
        style: TextStyle(
          fontSize: 13.0,
          color: HobbiesTheme.textSecondary,
          height: 1.45,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
        if (onRestart != null)
          ElevatedButton(
            onPressed: onRestart,
            child: const Text('Start New Capture'),
          ),
      ],
    );
  }
}

/// Dialog displayed when camera permission is denied (H78 / H107 / MAP-01).
class HobbiesMapCameraPermissionDialog extends StatelessWidget {
  final VoidCallback? onOpenSettings;

  const HobbiesMapCameraPermissionDialog({super.key, this.onOpenSettings});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('hobbies_map_camera_permission_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      title: const Row(
        children: <Widget>[
          Icon(Icons.camera_alt_outlined, color: HobbiesTheme.errorColor),
          SizedBox(width: 8.0),
          Expanded(
            child: Text(
              'Live Camera Required',
              style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: const Text(
        'Andril Map requires live in-app camera permission. '
        'Uploading existing photos from your device gallery is strictly disallowed.',
        style: TextStyle(
          fontSize: 13.0,
          color: HobbiesTheme.textSecondary,
          height: 1.45,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        if (onOpenSettings != null)
          ElevatedButton(
            onPressed: onOpenSettings,
            child: const Text('Open Settings'),
          ),
      ],
    );
  }
}

/// Informational notice when the user has already earned Flight Points for this place (H108).
class HobbiesMapAlreadyRewardedDialog extends StatelessWidget {
  final String attractionName;
  final VoidCallback? onContinueAnyway;

  const HobbiesMapAlreadyRewardedDialog({
    super.key,
    required this.attractionName,
    this.onContinueAnyway,
  });

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('hobbies_map_already_rewarded_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      title: const Row(
        children: <Widget>[
          Icon(Icons.info_outline_rounded, color: Color(0xFF0369A1)),
          SizedBox(width: 8.0),
          Expanded(
            child: Text(
              'Already Rewarded Place',
              style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: Text(
        'You have already earned Flight Points for "$attractionName". '
        'Repeated contributions for the same place award 0 additional Flight Points.',
        style: const TextStyle(
          fontSize: 13.0,
          color: HobbiesTheme.textSecondary,
          height: 1.45,
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        if (onContinueAnyway != null)
          ElevatedButton(
            onPressed: () {
              Navigator.of(context).pop();
              onContinueAnyway!();
            },
            child: const Text('Continue (0 FP)'),
          ),
      ],
    );
  }
}

/// Guide modal explaining approved Andril Map capture & reward rules (H119).
class HobbiesMapContributionGuideDialog extends StatelessWidget {
  const HobbiesMapContributionGuideDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      key: const Key('hobbies_map_guide_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      title: const Row(
        children: <Widget>[
          Icon(Icons.verified_user_outlined, color: HobbiesColors.primary),
          SizedBox(width: 8.0),
          Expanded(
            child: Text(
              'Contribution Guidelines',
              style: TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _GuideRuleRow(
            icon: Icons.camera_alt_rounded,
            text: 'Exactly one fresh in-app camera photo (no gallery uploads).',
          ),
          _GuideRuleRow(
            icon: Icons.place_outlined,
            text: 'Must be within 100 meters of the selected attraction.',
          ),
          _GuideRuleRow(
            icon: Icons.gps_fixed_rounded,
            text: 'GPS horizontal accuracy must be 30 meters or better.',
          ),
          _GuideRuleRow(
            icon: Icons.timer_outlined,
            text: 'Capture session must complete within 2 minutes (120s).',
          ),
          _GuideRuleRow(
            icon: Icons.admin_panel_settings_outlined,
            text:
                'Admin approval is required before public display or rewards. '
                'Eligible users can earn +5 once per attraction. The first committed eligible approval at an attraction can earn an independent +10 First Explorer reward. Pending submissions earn 0 and do not reserve the bonus.',
          ),
        ],
      ),
      actions: <Widget>[
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Got It'),
        ),
      ],
    );
  }
}

class _GuideRuleRow extends StatelessWidget {
  final IconData icon;
  final String text;

  const _GuideRuleRow({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, size: 17.0, color: const Color(0xFF064E3B)),
          const SizedBox(width: 8.0),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
                height: 1.35,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Detail modal inspecting an individual map contribution outcome (H33 / H34).
class HobbiesMapContributionDetailDialog extends StatelessWidget {
  final HobbiesMapContribution contribution;

  const HobbiesMapContributionDetailDialog({
    super.key,
    required this.contribution,
  });

  @override
  Widget build(BuildContext context) {
    final DateFormat fmt = DateFormat('MMM d, yyyy • h:mm a');
    final String statusLabel = switch (contribution.status) {
      HobbiesMapContributionStatus.approved => 'Approved',
      HobbiesMapContributionStatus.pending => 'Pending Admin Review',
      HobbiesMapContributionStatus.rejected => 'Not Approved',
    };
    final Color statusColor = switch (contribution.status) {
      HobbiesMapContributionStatus.approved => HobbiesColors.primary,
      HobbiesMapContributionStatus.pending => const Color(0xFFB45309),
      HobbiesMapContributionStatus.rejected => HobbiesTheme.errorColor,
    };

    return AlertDialog(
      key: const Key('hobbies_map_contribution_detail_dialog'),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20.0)),
      title: Text(
        contribution.attractionName,
        style: const TextStyle(fontSize: 17.0, fontWeight: FontWeight.w800),
      ),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 4.0,
              ),
              decoration: BoxDecoration(
                color: statusColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10.0),
              ),
              child: Text(
                statusLabel,
                style: TextStyle(
                  fontSize: 12.0,
                  fontWeight: FontWeight.w700,
                  color: statusColor,
                ),
              ),
            ),
            const SizedBox(height: 12.0),
            if (contribution.caption.isNotEmpty) ...<Widget>[
              Text(
                contribution.caption,
                style: const TextStyle(
                  fontSize: 13.0,
                  color: HobbiesTheme.textDark,
                ),
              ),
              const SizedBox(height: 10.0),
            ],
            Text(
              'Submitted: ${fmt.format(contribution.submittedAt.toLocal())}',
              style: const TextStyle(
                fontSize: 12.0,
                color: HobbiesTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 4.0),
            Text(
              'GPS Accuracy: ±${contribution.gpsAccuracyMeters.round()}m',
              style: const TextStyle(
                fontSize: 12.0,
                color: HobbiesTheme.textSecondary,
              ),
            ),
            const SizedBox(height: 8.0),
            Text(
              contribution.isApproved
                  ? 'Flight Points Awarded: +${contribution.awardedFlightPoints} FP'
                        '${contribution.isFirstExplorer ? ' (Includes First Explorer Bonus)' : ''}'
                  : 'Flight Points Awarded: 0 FP',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: contribution.isApproved
                    ? const Color(0xFF064E3B)
                    : HobbiesTheme.textSecondary,
              ),
            ),
            if (contribution.isRejected &&
                contribution.rejectionReason != null) ...<Widget>[
              const SizedBox(height: 10.0),
              Container(
                padding: const EdgeInsets.all(10.0),
                decoration: BoxDecoration(
                  color: const Color(0xFFFEF2F2),
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: const Color(0xFFFECACA)),
                ),
                child: Text(
                  'Reason: ${contribution.rejectionReason!}',
                  style: const TextStyle(
                    fontSize: 12.0,
                    color: HobbiesTheme.errorColor,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
      actions: <Widget>[
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Close'),
        ),
      ],
    );
  }
}
