import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';

/// Reusable card displaying a connected peer or pending request in the Hobbies module (CF-05).
///
/// Features:
/// - Avatar placeholder with initials and optional identity verification badge.
/// - Display name, primary hobby, city location, and optional biographical statement.
/// - Mutual interest tag chips.
/// - Configurable primary and secondary action buttons (e.g. Chat, Accept, Decline, Cancel).
/// - Full WCAG AA contrast compliance and minimum 48dp touch targets.
class HobbiesConnectionCard extends StatelessWidget {
  /// Opaque user identifier.
  final String userId;

  /// Display name of the peer.
  final String displayName;

  /// Primary hobby interest.
  final String primaryHobby;

  /// Coarse location or city.
  final String city;

  /// Optional biography.
  final String? bio;

  /// Whether the peer is identity verified.
  final bool isVerified;

  /// List of shared interest tags.
  final List<String> mutualInterests;

  /// Optional snippet of last chat message.
  final String? lastMessageSnippet;

  /// Primary action widget (e.g. Chat, Accept, Cancel).
  final Widget? primaryAction;

  /// Secondary action widget (e.g. Decline, More options).
  final Widget? secondaryAction;

  /// Callback when user taps the card.
  final VoidCallback? onTap;

  static const Color _primaryDark = Color(0xFF064E3B);
  static const Color _accentTeal = Color(0xFF0F766E);
  static const Color _badgeMint = Color(0xFFE6FAF4);
  static const Color _borderColor = Color(0xFFE2E8F0);

  const HobbiesConnectionCard({
    super.key,
    required this.userId,
    required this.displayName,
    required this.primaryHobby,
    required this.city,
    this.bio,
    this.isVerified = false,
    this.mutualInterests = const <String>[],
    this.lastMessageSnippet,
    this.primaryAction,
    this.secondaryAction,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: onTap != null,
      enabled: onTap != null,
      label: '$displayName, $primaryHobby creator in $city',
      child: Container(
        margin: const EdgeInsets.only(bottom: 12.0),
        decoration: BoxDecoration(
          color: HobbiesTheme.cardSurface,
          borderRadius: BorderRadius.circular(18.0),
          border: Border.all(color: _borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6.0,
              offset: const Offset(0.0, 2.0),
            ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(18.0),
            child: Padding(
              padding: const EdgeInsets.all(14.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  // Profile Row (Avatar + Name & Info)
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: <Widget>[
                      _buildAvatar(),
                      const SizedBox(width: 12.0),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Row(
                              children: <Widget>[
                                Flexible(
                                  child: Text(
                                    displayName,
                                    style: const TextStyle(
                                      fontSize: 15.0,
                                      fontWeight: FontWeight.w700,
                                      color: HobbiesTheme.textDark,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 2.0),
                            Text(
                              primaryHobby,
                              style: const TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: _accentTeal,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2.0),
                            Text(
                              lastMessageSnippet ?? city,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w400,
                                color: HobbiesTheme.textSecondary,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  // Optional Bio
                  if (bio != null && bio!.trim().isNotEmpty) ...[
                    const SizedBox(height: 10.0),
                    Text(
                      bio!,
                      style: const TextStyle(
                        fontSize: 12.0,
                        color: HobbiesTheme.textSecondary,
                        height: 1.35,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],

                  // Mutual Interests Chips
                  if (mutualInterests.isNotEmpty) ...[
                    const SizedBox(height: 8.0),
                    Wrap(
                      spacing: 6.0,
                      runSpacing: 4.0,
                      children: mutualInterests.take(3).map((interest) {
                        return Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8.0, vertical: 2.5),
                          decoration: BoxDecoration(
                            color: _badgeMint,
                            borderRadius: BorderRadius.circular(6.0),
                          ),
                          child: Text(
                            interest,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: _primaryDark,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],

                  // Actions Row
                  if (primaryAction != null || secondaryAction != null) ...[
                    const SizedBox(height: 12.0),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: <Widget>[
                        if (secondaryAction != null) ...[
                          secondaryAction!,
                          const SizedBox(width: 8.0),
                        ],
                        if (primaryAction != null) primaryAction!,
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAvatar() {
    final String initial = displayName.trim().isNotEmpty
        ? displayName.trim().substring(0, 1).toUpperCase()
        : '?';

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        CircleAvatar(
          radius: 24.0,
          backgroundColor: _badgeMint,
          child: Text(
            initial,
            style: const TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.w800,
              color: _primaryDark,
            ),
          ),
        ),
        if (isVerified)
          Positioned(
            right: -2.0,
            bottom: -2.0,
            child: Container(
              padding: const EdgeInsets.all(2.0),
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.verified_rounded,
                size: 14.0,
                color: Color(0xFF0F766E),
              ),
            ),
          ),
      ],
    );
  }
}
