import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import '../../domain/entities/hobbies_profile.dart';

/// Displays the authorized Hobbies module identity card (CF-01).
///
/// Renders only module-scoped Hobbies fields supplied by [profile].
/// Missing fields remain absent/unavailable rather than falling back to
/// fabricated names or locations. The Edit Profile entry delegates to the
/// M2-owned management flow via [onEditProfileTap] and remains explicitly
/// disabled when upstream M2 integration is unavailable.
class HobbiesProfileHeaderCard extends StatelessWidget {
  final HobbiesProfile profile;
  final VoidCallback? onEditProfileTap;
  final Widget Function(BuildContext context, String url)? avatarImageBuilder;

  const HobbiesProfileHeaderCard({
    super.key,
    required this.profile,
    this.onEditProfileTap,
    this.avatarImageBuilder,
  });

  static const Color _emeraldDark = Color(0xFF064E3B);
  static const Color _emeraldSurface = Color(0xFFE6FAF4);
  static const Color _borderColor = Color(0xFFE2E8F0);

  @override
  Widget build(BuildContext context) {
    final bool hasName = profile.displayName != null;
    final String headingText =
        profile.displayName ?? 'Display Name Unavailable';
    final bool hasCity = profile.city != null;
    final bool hasAboutMe = profile.aboutMe != null;
    final bool hasSkillOrGoal =
        profile.skillLevel != null || profile.weeklyGoalSummary != null;

    final String skillGoalLabel = <String>[
      if (profile.skillLevel != null) profile.skillLevel!,
      if (profile.weeklyGoalSummary != null) profile.weeklyGoalSummary!,
    ].join(' • ');

    return Semantics(
      container: true,
      label: 'Hobbies profile identity card for $headingText',
      child: Container(
        key: const Key('hobbies_profile_header_card'),
        width: double.infinity,
        padding: const EdgeInsets.all(18.0),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20.0),
          border: Border.all(color: _borderColor),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 10.0,
              offset: const Offset(0.0, 3.0),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _buildAvatar(context),
                const SizedBox(width: 14.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8.0,
                          vertical: 3.0,
                        ),
                        decoration: BoxDecoration(
                          color: _emeraldSurface,
                          borderRadius: BorderRadius.circular(8.0),
                        ),
                        child: const Text(
                          'Hobbies Profile',
                          style: TextStyle(
                            fontSize: 11.0,
                            fontWeight: FontWeight.w700,
                            color: _emeraldDark,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6.0),
                      Text(
                        headingText,
                        key: const Key('hobbies_profile_display_name'),
                        style: TextStyle(
                          fontSize: 18.0,
                          fontWeight: FontWeight.w800,
                          color: hasName
                              ? HobbiesTheme.textDark
                              : HobbiesTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4.0),
                      if (hasCity)
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            const Icon(
                              Icons.location_on_outlined,
                              size: 14.0,
                              color: HobbiesTheme.textSecondary,
                            ),
                            const SizedBox(width: 4.0),
                            Flexible(
                              child: Text(
                                profile.city!,
                                key: const Key('hobbies_profile_city_text'),
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  color: HobbiesTheme.textSecondary,
                                ),
                              ),
                            ),
                          ],
                        )
                      else
                        const Text(
                          'Location hidden or unavailable',
                          key: Key('hobbies_profile_city_unavailable'),
                          style: TextStyle(
                            fontSize: 12.0,
                            color: HobbiesTheme.textSecondary,
                          ),
                        ),
                      if (hasSkillOrGoal) ...<Widget>[
                        const SizedBox(height: 8.0),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 9.0,
                            vertical: 4.0,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF0FDF4),
                            borderRadius: BorderRadius.circular(8.0),
                            border: Border.all(color: const Color(0xFFBBF7D0)),
                          ),
                          child: Text(
                            skillGoalLabel,
                            style: const TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w700,
                              color: _emeraldDark,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14.0),
            if (hasAboutMe)
              Text(
                profile.aboutMe!,
                key: const Key('hobbies_profile_about_me_text'),
                style: const TextStyle(
                  fontSize: 13.5,
                  color: HobbiesTheme.textDark,
                  height: 1.4,
                ),
              )
            else
              const Text(
                'No About Me description added yet.',
                key: Key('hobbies_profile_about_me_unavailable'),
                style: TextStyle(
                  fontSize: 12.5,
                  color: HobbiesTheme.textSecondary,
                ),
              ),
            const SizedBox(height: 14.0),
            SizedBox(
              width: double.infinity,
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48.0),
                child: OutlinedButton.icon(
                  key: const Key('hobbies_profile_edit_button'),
                  onPressed: onEditProfileTap,
                  icon: const Icon(Icons.edit_outlined, size: 18.0),
                  label: Text(
                    onEditProfileTap != null
                        ? 'Edit Hobbies Profile'
                        : 'Edit Profile (M2 Integration Pending)',
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: onEditProfileTap != null
                        ? _emeraldDark
                        : HobbiesTheme.textSecondary,
                    side: BorderSide(
                      color: onEditProfileTap != null
                          ? const Color(0xFF0D9488)
                          : _borderColor,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12.0),
                    ),
                  ),
                ),
              ),
            ),
            if (onEditProfileTap == null) ...<Widget>[
              const SizedBox(height: 6.0),
              const Text(
                'Profile editing is managed by M2 profile services and is currently unavailable.',
                key: Key('hobbies_profile_edit_pending_notice'),
                style: TextStyle(
                  fontSize: 11.5,
                  color: HobbiesTheme.textSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildAvatar(BuildContext context) {
    final String? avatarUrl = profile.avatarUrl;
    if (avatarUrl != null && avatarImageBuilder != null) {
      return ClipOval(
        child: SizedBox(
          key: const Key('hobbies_profile_avatar'),
          width: 64.0,
          height: 64.0,
          child: avatarImageBuilder!(context, avatarUrl),
        ),
      );
    }

    if (avatarUrl != null && avatarUrl.startsWith('assets/')) {
      return ClipOval(
        child: SizedBox(
          key: const Key('hobbies_profile_avatar'),
          width: 64.0,
          height: 64.0,
          child: Image.asset(
            avatarUrl,
            fit: BoxFit.cover,
            errorBuilder: (_, __, ___) => _buildFallbackAvatarIcon(),
          ),
        ),
      );
    }

    return _buildFallbackAvatarIcon();
  }

  Widget _buildFallbackAvatarIcon() {
    final _PresetVisual visual = _resolvePresetVisual(profile.avatarPresetKey);
    return CircleAvatar(
      key: const Key('hobbies_profile_avatar'),
      radius: 32.0,
      backgroundColor: visual.backgroundColor,
      child: Icon(
        visual.icon,
        size: 30.0,
        color: _emeraldDark,
      ),
    );
  }

  _PresetVisual _resolvePresetVisual(String? presetKey) {
    switch (presetKey?.toLowerCase().trim()) {
      case 'photographer':
        return const _PresetVisual(
          icon: Icons.camera_alt_rounded,
          backgroundColor: Color(0xFFDCFCE7),
        );
      case 'artisan':
        return const _PresetVisual(
          icon: Icons.palette_rounded,
          backgroundColor: Color(0xFFFEF3C7),
        );
      case 'strategist':
        return const _PresetVisual(
          icon: Icons.extension_rounded,
          backgroundColor: Color(0xFFF3E8FF),
        );
      case 'explorer':
        return const _PresetVisual(
          icon: Icons.explore_rounded,
          backgroundColor: Color(0xFFE0F2FE),
        );
      default:
        return const _PresetVisual(
          icon: Icons.person_outline_rounded,
          backgroundColor: Color(0xFFE6FAF4),
        );
    }
  }
}

class _PresetVisual {
  final IconData icon;
  final Color backgroundColor;

  const _PresetVisual({
    required this.icon,
    required this.backgroundColor,
  });
}
