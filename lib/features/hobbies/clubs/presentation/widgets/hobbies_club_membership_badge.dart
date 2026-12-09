import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import '../../domain/entities/hobbies_club.dart';

/// Badge displaying the user's relationship with a club.
class HobbiesClubMembershipBadge extends StatelessWidget {
  final HobbiesClubMembershipStatus? status;

  const HobbiesClubMembershipBadge({
    super.key,
    required this.status,
  });

  @override
  Widget build(BuildContext context) {
    final HobbiesClubMembershipStatus? resolvedStatus = status;
    if (resolvedStatus == null ||
        resolvedStatus == HobbiesClubMembershipStatus.notMember) {
      return const SizedBox.shrink();
    }

    final Color bg;
    final Color fg;
    final String label;
    final IconData icon;

    switch (resolvedStatus) {
      case HobbiesClubMembershipStatus.owner:
        bg = const Color(0xFF064E3B);
        fg = Colors.white;
        label = 'Creator';
        icon = Icons.verified_user_rounded;
        break;
      case HobbiesClubMembershipStatus.member:
        bg = const Color(0xFFE6FAF4);
        fg = const Color(0xFF064E3B);
        label = 'Member';
        icon = Icons.check_circle_outline_rounded;
        break;
      case HobbiesClubMembershipStatus.pendingApproval:
        bg = const Color(0xFFFEF3C7);
        fg = const Color(0xFF92400E);
        label = 'Pending';
        icon = Icons.hourglass_top_rounded;
        break;
      case HobbiesClubMembershipStatus.clubFull:
        bg = const Color(0xFFFEE2E2);
        fg = HobbiesTheme.errorColor;
        label = 'Full';
        icon = Icons.block_rounded;
        break;
      case HobbiesClubMembershipStatus.closed:
        bg = const Color(0xFFE2E8F0);
        fg = const Color(0xFF475569);
        label = 'Closed';
        icon = Icons.archive_outlined;
        break;
      case HobbiesClubMembershipStatus.notMember:
        return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7.0, vertical: 3.0),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10.0),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 11.0, color: fg),
          const SizedBox(width: 4.0),
          Text(
            label,
            style: TextStyle(
              fontSize: 10.0,
              fontWeight: FontWeight.w700,
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}
