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
/// - Title, location pin (truthful fallback when unavailable), description, and capacity meter.
/// - Hobby tag chips (up to 3 tags).
/// - Fail-closed admission button: prevents Join Club / Request to Join fallthrough
///   when admission is prohibited (closed, full, expired premium cap) or when
///   backend admission authorization (`canJoin` / `canRequestJoin`) or callbacks
///   are unavailable.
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
        _bannerGradients[club.bannerIndex.abs() % _bannerGradients.length];
    final String locationDisplay =
        (club.location != null && club.location!.trim().isNotEmpty)
            ? club.location!
            : 'Location unavailable';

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
                      if (club.membershipStatus != null &&
                          club.membershipStatus !=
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
                      if (club.isPremium == true &&
                          club.isPremiumExpired != true)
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
                          locationDisplay,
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
    final bool hasCallback = onActionTap != null;

    if (club.membershipStatus == HobbiesClubMembershipStatus.owner) {
      return _buildOutlinedAction(
        key: actionKey,
        icon: Icons.shield_rounded,
        label: 'Your Club (Organizer)',
        onPressed: onActionTap,
        enabled: hasCallback,
        foregroundColor: const Color(0xFF064E3B),
        borderColor: const Color(0xFF064E3B),
      );
    }

    if (club.membershipStatus == HobbiesClubMembershipStatus.member) {
      return _buildElevatedAction(
        key: actionKey,
        icon: Icons.forum_outlined,
        label: 'Open Discussions',
        onPressed: onActionTap,
        enabled: hasCallback,
      );
    }

    if (club.membershipStatus == HobbiesClubMembershipStatus.pendingApproval) {
      return _buildOutlinedAction(
        key: actionKey,
        icon: Icons.hourglass_top_rounded,
        label: 'Request Pending (Manage)',
        onPressed: onActionTap,
        enabled: hasCallback,
        foregroundColor: const Color(0xFF92400E),
        backgroundColor: const Color(0xFFFEF3C7),
        borderColor: const Color(0xFFFDE68A),
      );
    }

    if (club.isClosed == true ||
        club.membershipStatus == HobbiesClubMembershipStatus.closed) {
      return _buildDisabledAction(
        key: actionKey,
        icon: Icons.archive_outlined,
        label: 'Club Closed',
      );
    }

    if (club.isPremiumExpiredBlocked) {
      return _buildDisabledAction(
        key: actionKey,
        icon: Icons.info_outline_rounded,
        label: 'Joining Paused (Limit Reached)',
        foregroundColor: HobbiesTheme.errorColor,
        borderColor: const Color(0xFFFECACA),
      );
    }

    if (club.isAtCapacity ||
        club.membershipStatus == HobbiesClubMembershipStatus.clubFull) {
      return _buildDisabledAction(
        key: actionKey,
        icon: Icons.block_rounded,
        label: 'Club Full',
      );
    }

    if (club.requiresRequest) {
      return _buildElevatedAction(
        key: actionKey,
        icon: Icons.send_rounded,
        label: 'Request to Join',
        onPressed: onActionTap,
        enabled: hasCallback,
      );
    }

    if (club.canJoinDirectly) {
      return _buildElevatedAction(
        key: actionKey,
        icon: Icons.group_add_rounded,
        label: 'Join Club',
        onPressed: onActionTap,
        enabled: hasCallback,
      );
    }

    // Fail-closed: prevent fallthrough to Join Club / Request to Join when
    // admission authority is unavailable (`canJoin` / `canRequestJoin` null/false)
    // or lifecycle/privacy metadata is missing.
    return _buildDisabledAction(
      key: actionKey,
      icon: Icons.lock_outline_rounded,
      label: 'Admission Unavailable',
    );
  }

  Widget _buildElevatedAction({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required bool enabled,
  }) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: '$label for ${club.name}',
      child: SizedBox(
        width: double.infinity,
        height: 38.0,
        child: ElevatedButton.icon(
          key: key,
          onPressed: enabled ? onPressed : null,
          icon: Icon(icon, size: 15.0),
          label: Text(
            label,
            style: const TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF064E3B),
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFFE2E8F0),
            disabledForegroundColor: const Color(0xFF94A3B8),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOutlinedAction({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required bool enabled,
    required Color foregroundColor,
    required Color borderColor,
    Color? backgroundColor,
  }) {
    return Semantics(
      button: true,
      enabled: enabled,
      label: '$label for ${club.name}',
      child: SizedBox(
        width: double.infinity,
        height: 38.0,
        child: OutlinedButton.icon(
          key: key,
          onPressed: enabled ? onPressed : null,
          icon: Icon(icon, size: 15.0),
          label: Text(
            label,
            style: const TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: foregroundColor,
            backgroundColor: enabled ? backgroundColor : const Color(0xFFF8FAFC),
            disabledForegroundColor: const Color(0xFF94A3B8),
            side: BorderSide(
              color: enabled ? borderColor : const Color(0xFFE2E8F0),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDisabledAction({
    required Key key,
    required IconData icon,
    required String label,
    Color foregroundColor = const Color(0xFF64748B),
    Color borderColor = const Color(0xFFE2E8F0),
  }) {
    return Semantics(
      button: true,
      enabled: false,
      label: '$label for ${club.name}',
      child: SizedBox(
        width: double.infinity,
        height: 38.0,
        child: OutlinedButton.icon(
          key: key,
          onPressed: null,
          icon: Icon(icon, size: 15.0),
          label: Text(
            label,
            style: const TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: foregroundColor,
            disabledForegroundColor: foregroundColor,
            backgroundColor: const Color(0xFFF8FAFC),
            side: BorderSide(color: borderColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12.0),
            ),
          ),
        ),
      ),
    );
  }
}
