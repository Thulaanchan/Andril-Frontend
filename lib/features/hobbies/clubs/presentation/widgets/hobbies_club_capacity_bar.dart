import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import '../../domain/entities/hobbies_club.dart';

/// Visual capacity meter for Hobbies Clubs (DEC-04, CF-06, CF-07).
///
/// Handles unavailable capacity metrics truthfully without fabricating
/// default limits or remaining spots.
class HobbiesClubCapacityBar extends StatelessWidget {
  final HobbiesClub club;
  final bool showLabel;

  const HobbiesClubCapacityBar({
    super.key,
    required this.club,
    this.showLabel = true,
  });

  @override
  Widget build(BuildContext context) {
    final Color barColor;
    final String statusText;
    final double barValue;

    if (!club.hasCapacityData) {
      if (club.isPremiumExpiredBlocked) {
        barColor = HobbiesTheme.errorColor;
        statusText = club.memberCount != null
            ? '${club.memberCount} Members (Premium Expired)'
            : 'Capacity Unavailable (Premium Expired)';
      } else {
        barColor = const Color(0xFF94A3B8);
        statusText = club.memberCount != null
            ? '${club.memberCount} Members (Capacity Unavailable)'
            : 'Capacity Unavailable';
      }
      barValue = 0.0;
    } else if (club.isPremiumExpiredBlocked) {
      barColor = HobbiesTheme.errorColor;
      statusText =
          '${club.memberCount} / ${club.maxCapacity} Members (Premium Expired)';
      barValue = club.capacityRatio ?? 0.0;
    } else if (club.isAtCapacity) {
      barColor = HobbiesTheme.errorColor;
      statusText = 'At Capacity (${club.memberCount}/${club.maxCapacity})';
      barValue = club.capacityRatio ?? 1.0;
    } else if ((club.capacityRatio ?? 0.0) >= 0.8) {
      barColor = const Color(0xFFD97706); // Amber warning
      statusText = '${club.memberCount} / ${club.maxCapacity} Members';
      barValue = club.capacityRatio ?? 0.0;
    } else {
      barColor = HobbiesColors.primary;
      statusText = '${club.memberCount} / ${club.maxCapacity} Members';
      barValue = club.capacityRatio ?? 0.0;
    }

    final String fullStatusText =
        (club.isPremium == true && club.isPremiumExpired != true)
            ? '$statusText • Premium Tier'
            : statusText;

    final int? remaining = club.spotsRemaining;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        if (showLabel) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: <Widget>[
              Flexible(
                child: Text(
                  fullStatusText,
                  style: TextStyle(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w700,
                    color: club.isAtCapacity || club.isPremiumExpiredBlocked
                        ? HobbiesTheme.errorColor
                        : HobbiesTheme.textSecondary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (remaining != null &&
                  remaining > 0 &&
                  !club.isPremiumExpiredBlocked)
                Text(
                  '$remaining spots left',
                  style: const TextStyle(
                    fontSize: 10.0,
                    fontWeight: FontWeight.w600,
                    color: HobbiesTheme.textSecondary,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 6.0),
        ],
        ClipRRect(
          borderRadius: BorderRadius.circular(4.0),
          child: LinearProgressIndicator(
            value: barValue,
            backgroundColor: const Color(0xFFE2E8F0),
            valueColor: AlwaysStoppedAnimation<Color>(barColor),
            minHeight: 6.0,
          ),
        ),
      ],
    );
  }
}
