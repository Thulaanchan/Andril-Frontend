import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/home/widgets/hobbies_xp_card.dart';
import '../domain/entities/hobbies_profile.dart';

/// Displays approved Hobbies-specific progress indicators, navigation shortcuts,
/// and read-only M2 privacy standing.
///
/// Security & Contract Invariants:
/// - Never displays fabricated XP, level, or Flight Points figures (`null` renders
///   unavailable notice).
/// - Never implements client-authoritative privacy or deactivation mutations.
/// - Excludes cross-module routes or unapproved integrations.
class HobbiesProfileIndicatorsSection extends StatelessWidget {
  final HobbiesProfile profile;
  final VoidCallback? onFlightPointsTap;
  final VoidCallback? onXpTap;
  final VoidCallback? onClubsTap;
  final VoidCallback? onConnectionsTap;
  final VoidCallback? onMapContributionsTap;

  const HobbiesProfileIndicatorsSection({
    super.key,
    required this.profile,
    this.onFlightPointsTap,
    this.onXpTap,
    this.onClubsTap,
    this.onConnectionsTap,
    this.onMapContributionsTap,
  });

  static const Color _emeraldDark = Color(0xFF064E3B);
  static const Color _borderColor = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    final String fpValue =
        profile.flightPoints != null ? '${profile.flightPoints} FP' : 'Unavailable';

    final String visibilitySummary = _resolveVisibilitySummary();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        // Approved Hobbies XP Card (strictly segregated from Flight Points & Coins)
        HobbiesXpCard(
          currentXp: profile.hobbiesXp,
          targetXp: profile.targetXp,
          level: profile.hobbiesLevel,
          onTap: onXpTap,
        ),
        const SizedBox(height: 12.0),

        // Approved Flight Points Summary Tile
        Material(
          color: const Color(0xFF0F2530),
          borderRadius: BorderRadius.circular(18.0),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const Key('hobbies_profile_flight_points_card'),
            onTap: onFlightPointsTap,
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                children: <Widget>[
                  Container(
                    width: 40.0,
                    height: 40.0,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                    child: const Icon(
                      Icons.flight_takeoff_rounded,
                      color: Color(0xFFFBBF24),
                      size: 20.0,
                    ),
                  ),
                  const SizedBox(width: 12.0),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        const Text(
                          'Flight Points',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: Colors.white70,
                          ),
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          fpValue,
                          key: const Key('hobbies_profile_flight_points_value'),
                          style: const TextStyle(
                            fontSize: 17.0,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (onFlightPointsTap != null)
                    const Icon(
                      Icons.chevron_right_rounded,
                      color: Colors.white70,
                    ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 14.0),

        // Read-only M2 Privacy & Isolation Standing Card
        Container(
          key: const Key('hobbies_profile_privacy_standing_card'),
          width: double.infinity,
          padding: const EdgeInsets.all(16.0),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: const Color(0xFFBBF7D0)),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(
                Icons.shield_outlined,
                color: _emeraldDark,
                size: 20.0,
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Module Isolation & Visibility',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                        color: _emeraldDark,
                      ),
                    ),
                    const SizedBox(height: 4.0),
                    Text(
                      visibilitySummary,
                      style: const TextStyle(
                        fontSize: 12.0,
                        color: _emeraldDark,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 4.0),
                    const Text(
                      'Your Hobbies identity and media stay strictly private within this module. Account-level privacy and module lifecycle settings remain managed by M2.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: HobbiesTheme.textDark,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14.0),

        // Approved In-Module Quick Links
        Material(
          color: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18.0),
            side: const BorderSide(color: _borderColor),
          ),
          clipBehavior: Clip.antiAlias,
          child: Column(
            children: <Widget>[
              _buildActionTile(
                key: const Key('hobbies_profile_clubs_link'),
                icon: Icons.groups_outlined,
                title: 'My Hobbies Clubs',
                subtitle: onClubsTap != null
                    ? 'View joined clubs and club discovery'
                    : 'Clubs route unavailable',
                onTap: onClubsTap,
              ),
              const Divider(height: 1.0, color: _borderColor),
              _buildActionTile(
                key: const Key('hobbies_profile_connections_link'),
                icon: Icons.people_outline_rounded,
                title: 'Hobby Connections',
                subtitle: onConnectionsTap != null
                    ? 'Manage approved hobbyist connections'
                    : 'Connections route unavailable',
                onTap: onConnectionsTap,
              ),
              const Divider(height: 1.0, color: _borderColor),
              _buildActionTile(
                key: const Key('hobbies_profile_map_contributions_link'),
                icon: Icons.map_outlined,
                title: 'Andril Map Contributions',
                subtitle: onMapContributionsTap != null
                    ? 'Inspect verified live place submissions'
                    : 'Andril Map integration pending',
                onTap: onMapContributionsTap,
              ),
            ],
          ),
        ),
      ],
    );
  }

  String _resolveVisibilitySummary() {
    if (profile.isDiscoverable == null && profile.isConnectionsOnly == null) {
      return 'Visibility status unavailable (managed by M2 privacy settings).';
    }
    final String scope = profile.isConnectionsOnly == true
        ? 'Connections & Club Co-Members Only'
        : (profile.isDiscoverable == true
            ? 'Discoverable within Hobbies'
            : 'Hidden from Hobbies Discovery');
    if (profile.allowMapCityVisibility == true) {
      return '$scope • Map city visibility enabled';
    }
    if (profile.allowMapCityVisibility == false) {
      return '$scope • Map city hidden';
    }
    return scope;
  }

  Widget _buildActionTile({
    required Key key,
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback? onTap,
  }) {
    final bool enabled = onTap != null;
    return ListTile(
      key: key,
      enabled: enabled,
      onTap: onTap,
      minVerticalPadding: 12.0,
      leading: CircleAvatar(
        backgroundColor:
            enabled ? const Color(0xFFE6FAF4) : const Color(0xFFF1F5F9),
        child: Icon(
          icon,
          size: 20.0,
          color: enabled ? _emeraldDark : HobbiesTheme.textSecondary,
        ),
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 13.5,
          fontWeight: FontWeight.w700,
          color: enabled ? HobbiesTheme.textDark : HobbiesTheme.textSecondary,
        ),
      ),
      subtitle: Text(
        subtitle,
        style: const TextStyle(
          fontSize: 12.0,
          color: HobbiesTheme.textSecondary,
        ),
      ),
      trailing: enabled
          ? const Icon(Icons.chevron_right_rounded, color: _emeraldDark)
          : const Icon(Icons.lock_outline_rounded,
              size: 18.0, color: HobbiesTheme.textSecondary),
    );
  }
}
