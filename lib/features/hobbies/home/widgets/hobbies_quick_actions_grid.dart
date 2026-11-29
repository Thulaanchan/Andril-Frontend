import 'package:flutter/material.dart';

import '../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../../app/themes/hobbies/hobbies_typography.dart';

/// Reusable Quick Actions Grid component for the ANDRIL Hobbies Home screen.
///
/// Implements the 2x2 feature launcher grid identified in the Hobbies 2.0
/// prototype (`01_home.png` / `quick_actions_grid.dart`) using verified
/// production Hobbies theme tokens and accessibility standards.
///
/// Layout Order:
/// - Row 1: "My Connections" | "My Hobbies Media"
/// - Row 2: "Andril Diary"   | "Andril Map"
///
/// Invariants:
/// - Gallery navigation contract: The "My Hobbies Media" card must retain
///   [Key('hobbies_home_gallery_card')] to satisfy existing routing tests.
/// - Injected navigation: Does not import or mutate application routers directly.
/// - Unavailability handling: When an injected callback is null, renders an
///   accessible non-interactive state while strictly preserving readable
///   WCAG AA text contrast.
/// - Responsive adaptation: Automatically reflows from a two-column grid into a
///   single-column stack on constrained viewports (< 320dp) or large text scaling.
class HobbiesQuickActionsGrid extends StatelessWidget {
  /// Callback invoked when the user activates the My Connections card.
  final VoidCallback? onConnectionsTap;

  /// Callback invoked when the user activates the My Hobbies Media card.
  final VoidCallback? onGalleryTap;

  /// Callback invoked when the user activates the Andril Diary card.
  final VoidCallback? onDiaryTap;

  /// Callback invoked when the user activates the Andril Map card.
  final VoidCallback? onMapTap;

  /// Creates a [HobbiesQuickActionsGrid].
  const HobbiesQuickActionsGrid({
    super.key,
    this.onConnectionsTap,
    this.onGalleryTap,
    this.onDiaryTap,
    this.onMapTap,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double textScale = MediaQuery.textScalerOf(context).scale(1.0);
        final bool useSingleColumn =
            constraints.maxWidth < 320.0 || textScale > 1.45;

        final Widget connectionsCard = _HobbiesQuickActionCard(
          key: const Key('hobbies_quick_action_connections_card'),
          title: 'My Connections',
          subtitle: 'Meet hobby friends',
          icon: Icons.people_outline_rounded,
          onTap: onConnectionsTap,
        );

        final Widget galleryCard = _HobbiesQuickActionCard(
          key: const Key('hobbies_home_gallery_card'),
          title: 'My Hobbies Media',
          subtitle: 'Photos of your hobbies',
          icon: Icons.photo_library_outlined,
          onTap: onGalleryTap,
        );

        final Widget diaryCard = _HobbiesQuickActionCard(
          key: const Key('hobbies_quick_action_diary_card'),
          title: 'Andril Diary',
          subtitle: 'Your private reflections',
          icon: Icons.menu_book_outlined,
          onTap: onDiaryTap,
        );

        final Widget mapCard = _HobbiesQuickActionCard(
          key: const Key('hobbies_quick_action_map_card'),
          title: 'Andril Map',
          subtitle: 'Explore approved places',
          icon: Icons.location_on_rounded,
          onTap: onMapTap,
        );

        if (useSingleColumn) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              connectionsCard,
              const SizedBox(height: 10.0),
              galleryCard,
              const SizedBox(height: 10.0),
              diaryCard,
              const SizedBox(height: 10.0),
              mapCard,
            ],
          );
        }

        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(child: connectionsCard),
                  const SizedBox(width: 10.0),
                  Expanded(child: galleryCard),
                ],
              ),
            ),
            const SizedBox(height: 10.0),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  Expanded(child: diaryCard),
                  const SizedBox(width: 10.0),
                  Expanded(child: mapCard),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/// Private card component rendering individual Quick Action entries.
class _HobbiesQuickActionCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onTap;

  const _HobbiesQuickActionCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bool isEnabled = onTap != null;

    // Visual styling parameters based on availability
    final LinearGradient cardGradient = isEnabled
        ? const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              HobbiesTheme.cardSurface,
              Color(0xFFF0FDF4),
            ],
          )
        : const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[
              HobbiesTheme.cardSurface,
              Color(0xFFF8FAFC),
            ],
          );

    final Color borderColor =
        isEnabled ? const Color(0xFFD1FAE5) : const Color(0xFFE2E8F0);
    final Color iconBgColor =
        isEnabled ? const Color(0xFFE0F7FA) : const Color(0xFFF1F5F9);
    final Color iconColor =
        isEnabled ? const Color(0xFF0891B2) : const Color(0xFF94A3B8);

    // Text contrast is strictly preserved at full opacity (>= 4.5:1 WCAG AA)
    // even when disabled, satisfying the explicit accessibility requirement.
    final TextStyle titleStyle = HobbiesTypography.buttonLabel.copyWith(
      color: HobbiesTheme.textDark,
      fontWeight: FontWeight.w700,
      fontSize: 13.0,
      height: 1.2,
    );

    final TextStyle subtitleStyle = HobbiesTypography.caption.copyWith(
      color: HobbiesTheme.textSecondary,
      fontSize: 10.5,
      height: 1.25,
    );

    return Semantics(
      container: true,
      button: true,
      enabled: isEnabled,
      label:
          isEnabled ? '$title, $subtitle' : '$title, $subtitle (Unavailable)',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16.0),
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              minHeight: 68.0,
              minWidth: 48.0,
            ),
            child: Ink(
              padding: const EdgeInsets.symmetric(
                horizontal: 10.0,
                vertical: 10.0,
              ),
              decoration: BoxDecoration(
                gradient: cardGradient,
                borderRadius: BorderRadius.circular(16.0),
                border: Border.all(color: borderColor, width: 1.0),
                boxShadow: isEnabled
                    ? <BoxShadow>[
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.03),
                          blurRadius: 8.0,
                          offset: const Offset(0.0, 2.0),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                children: <Widget>[
                  // Circular Icon Container
                  Container(
                    width: 34.0,
                    height: 34.0,
                    decoration: BoxDecoration(
                      color: iconBgColor,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      icon,
                      size: 18.0,
                      color: iconColor,
                    ),
                  ),
                  const SizedBox(width: 8.0),
                  // Labels
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Wrap(
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 4.0,
                          runSpacing: 2.0,
                          children: <Widget>[
                            Text(
                              title,
                              style: titleStyle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if (!isEnabled)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 4.0,
                                  vertical: 1.0,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(4.0),
                                  border: Border.all(
                                    color: const Color(0xFFCBD5E1),
                                    width: 0.8,
                                  ),
                                ),
                                child: Text(
                                  'Unavailable',
                                  style: HobbiesTypography.caption.copyWith(
                                    fontSize: 8.5,
                                    fontWeight: FontWeight.w600,
                                    color: HobbiesTheme.textDark,
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 2.0),
                        Text(
                          subtitle,
                          style: subtitleStyle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
