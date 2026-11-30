import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import '../../domain/entities/hobbies_club.dart';
import 'hobbies_club_capacity_bar.dart';
import 'hobbies_club_membership_badge.dart';
import 'hobbies_club_privacy_badge.dart';

/// ANDRIL Hobbies Club Card (CF-06, CF-07, J07).
///
/// Features:
/// - Distinct gradient banner with category pill, privacy badge, and membership badge.
/// - Title, location pin, description, and capacity meter.
/// - Hobby tag chips (up to 3 tags).
/// - Truthful action button respecting current membership standing and nullable callbacks.
class HobbiesClubCard extends StatelessWidget {
  final HobbiesClub club;
  final VoidCallback? onTap;
  final VoidCallback? onActionTap;

  const HobbiesClubCard({
    super.key,
    required this.club,
    this.onTap,
    this.onActionTap,
  });

  static const List<List<Color>> _bannerGradients = <List<Color>>[
    <Color>[Color(0xFF064E3B), Color(0xFF0D9488)], // Teal forest
    <Color>[Color(0xFF1E3A8A), Color(0xFF3B82F6)], // Oceanic blue
    <Color>[Color(0xFF78350F), Color(0xFFD97706)], // Warm amber earth
    <Color>[Color(0xFF4C1D95), Color(0xFF8B5CF6)], // Deep violet
    <Color>[Color(0xFF134E4A), Color(0xFF14B8A6)], // Emerald mint
    <Color>[Color(0xFF831843), Color(0xFFEC4899)], // Rose magenta
    <Color>[Color(0xFF1E293B), Color(0xFF475569)], // Slate dark
    <Color>[Color(0xFF7C2D12), Color(0xFFEA580C)], // Terracotta orange
    <Color>[Color(0xFF065F46), Color(0xFF10B981)], // Forest green
  ];

  @override
  Widget build(BuildContext context) {
    final List<Color> gradient =
        _bannerGradients[club.bannerIndex % _bannerGradients.length];

    return Material(
      key: Key('hobbies_club_card_${club.id}'),
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20.0),
        side: const BorderSide(color: Color(0xFFE2E8F0)),
      ),
      elevation: 0.5,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            // Top Banner with Category & Badges
            Container(
              height: 72.0,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: gradient,
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              padding:
                  const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Category Pill
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 3.0,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: Text(
                        club.category,
                        style: const TextStyle(
                          fontSize: 10.0,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8.0),

                  // Privacy & Membership Badges
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      HobbiesClubPrivacyBadge(isPrivate: club.isPrivate),
                      if (club.membershipStatus !=
                          HobbiesClubMembershipStatus.notMember) ...[
                        const SizedBox(width: 6.0),
                        HobbiesClubMembershipBadge(
                            status: club.membershipStatus),
                      ],
                    ],
                  ),
                ],
              ),
            ),

            // Card Body
            Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Title Row
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          club.name,
                          style: const TextStyle(
                            fontSize: 16.0,
                            fontWeight: FontWeight.w800,
                            color: HobbiesTheme.textDark,
                            letterSpacing: -0.2,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (club.isPremium && !club.isPremiumExpired)
                        const Padding(
                          padding: EdgeInsets.only(left: 4.0),
                          child: Icon(
                            Icons.star_rounded,
                            size: 16.0,
                            color: Color(0xFFD97706),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 4.0),

                  // Location
                  Row(
                    children: <Widget>[
                      const Icon(
                        Icons.location_on_outlined,
                        size: 13.0,
                        color: HobbiesTheme.textSecondary,
                      ),
                      const SizedBox(width: 3.0),
                      Flexible(
                        child: Text(
                          club.location,
                          style: const TextStyle(
                            fontSize: 12.0,
                            color: HobbiesTheme.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8.0),

                  // Description
                  Text(
                    club.description,
                    style: const TextStyle(
                      fontSize: 12.0,
                      color: HobbiesTheme.textSecondary,
                      height: 1.35,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 12.0),

                  // Capacity Bar
                  HobbiesClubCapacityBar(club: club),
                  const SizedBox(height: 12.0),

                  // Tags
                  if (club.tags.isNotEmpty) ...[
                    Wrap(
                      spacing: 5.0,
                      runSpacing: 4.0,
                      children: club.tags.take(3).map((tag) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6.0,
                            vertical: 2.0,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF1F5F9),
                            borderRadius: BorderRadius.circular(6.0),
                          ),
                          child: Text(
                            '#$tag',
                            style: const TextStyle(
                              fontSize: 10.0,
                              fontWeight: FontWeight.w600,
                              color: HobbiesTheme.textSecondary,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 14.0),
                  ],

                  // Action Button
                  _buildActionButton(context),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionButton(BuildContext context) {
    final Key actionKey = Key('hobbies_club_action_button_${club.id}');

    if (club.membershipStatus == HobbiesClubMembershipStatus.owner) {
      return SizedBox(
        width: double.infinity,
        height: 38.0,
        child: OutlinedButton.icon(
          key: actionKey,
          onPressed: onActionTap,
          icon: const Icon(Icons.shield_rounded, size: 15.0),
          label: const Text(
            'Your Club (Organizer)',
            style: TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF064E3B),
            side: const BorderSide(color: Color(0xFF064E3B)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
        ),
      );
    }

    if (club.membershipStatus == HobbiesClubMembershipStatus.member) {
      return SizedBox(
        width: double.infinity,
        height: 38.0,
        child: ElevatedButton.icon(
          key: actionKey,
          onPressed: onActionTap,
          icon: const Icon(Icons.forum_outlined, size: 15.0),
          label: const Text(
            'Open Discussions',
            style: TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF064E3B),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
        ),
      );
    }

    if (club.membershipStatus == HobbiesClubMembershipStatus.pendingApproval) {
      return SizedBox(
        width: double.infinity,
        height: 38.0,
        child: OutlinedButton.icon(
          key: actionKey,
          onPressed: onActionTap,
          icon: const Icon(Icons.hourglass_top_rounded, size: 15.0),
          label: const Text(
            'Request Pending (Manage)',
            style: TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF92400E),
            backgroundColor: const Color(0xFFFEF3C7),
            side: const BorderSide(color: Color(0xFFFDE68A)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
        ),
      );
    }

    if (club.isClosed) {
      return SizedBox(
        width: double.infinity,
        height: 38.0,
        child: OutlinedButton.icon(
          key: actionKey,
          onPressed: null,
          icon: const Icon(Icons.archive_outlined, size: 15.0),
          label: const Text(
            'Club Closed',
            style: TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF94A3B8),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
        ),
      );
    }

    if (club.isAtCapacity ||
        club.membershipStatus == HobbiesClubMembershipStatus.clubFull) {
      return SizedBox(
        width: double.infinity,
        height: 38.0,
        child: OutlinedButton.icon(
          key: actionKey,
          onPressed: null,
          icon: const Icon(Icons.block_rounded, size: 15.0),
          label: const Text(
            'Club Full',
            style: TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: const Color(0xFF94A3B8),
            side: const BorderSide(color: Color(0xFFE2E8F0)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
        ),
      );
    }

    if (club.requiresRequest) {
      return SizedBox(
        width: double.infinity,
        height: 38.0,
        child: ElevatedButton.icon(
          key: actionKey,
          onPressed: onActionTap,
          icon: const Icon(Icons.send_rounded, size: 15.0),
          label: const Text(
            'Request to Join',
            style: TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF064E3B),
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
        ),
      );
    }

    return SizedBox(
      width: double.infinity,
      height: 38.0,
      child: ElevatedButton.icon(
        key: actionKey,
        onPressed: onActionTap,
        icon: const Icon(Icons.group_add_rounded, size: 15.0),
        label: const Text(
            'Join Club',
            style: TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF064E3B),
          foregroundColor: Colors.white,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12.0),
          ),
        ),
      ),
    );
  }
}
