import 'package:flutter/material.dart';

import '../../../../app/themes/hobbies/hobbies_theme.dart';

/// Reusable presentation component displaying the dedicated Hobbies Gallery entry card.
///
/// Implements checkpoint M3-CP-03B-06 adhering to ANDRIL production specifications:
/// - Reusable presentation-only entry point for the Hobbies Gallery (HOB-01).
/// - Displays optional section heading ('Hobbies Gallery' + 'Authorized module-private photos (HOB-01)').
/// - Dedicated entry card with recognizable gallery icon ([Icons.photo_library_outlined]).
/// - Clear gallery title ('Photo Gallery') and photo-focused descriptive text.
/// - Navigation affordance: chevron forward indicator.
/// - Distinct unique key [Key('hobbies_home_gallery_entry_card')] separating this entry point
///   from the Quick Actions Grid ([Key('hobbies_home_gallery_card')]) and Hero Banner CTA
///   ([Key('hobbies_hero_banner_gallery_btn')]).
/// - Injected navigation: Accepts nullable [onGalleryTap]. When null, renders a visible,
///   accessible, non-interactive unavailable state with WCAG AA compliant contrast.
/// - Privacy: Zero fabricated photo counts, zero remote image loading, zero Photo Portfolios.
class HobbiesGalleryEntryCard extends StatelessWidget {
  /// Section heading displayed above the card (defaults to 'Hobbies Gallery').
  ///
  /// Set to null or empty to hide the section title.
  final String? sectionTitle;

  /// Optional subtitle displayed beneath the section heading.
  ///
  /// Defaults to 'Authorized module-private photos (HOB-01)'.
  final String? sectionSubtitle;

  /// Main title for the gallery entry card (defaults to 'Photo Gallery').
  final String title;

  /// Descriptive subtitle for the gallery entry card when enabled.
  ///
  /// Defaults to 'Browse, upload, and manage your private Hobbies moments'.
  final String subtitle;

  /// Descriptive subtitle displayed when [onGalleryTap] is null (unavailable state).
  ///
  /// Defaults to 'Photo Gallery is currently unavailable'.
  final String unavailableSubtitle;

  /// Callback invoked when the user activates the card.
  ///
  /// When null, the card renders in a visible, accessible, non-interactive unavailable state.
  final VoidCallback? onGalleryTap;

  /// Creates a [HobbiesGalleryEntryCard].
  const HobbiesGalleryEntryCard({
    super.key,
    this.sectionTitle = 'Hobbies Gallery',
    this.sectionSubtitle = 'Authorized module-private photos (HOB-01)',
    this.title = 'Photo Gallery',
    this.subtitle = 'Browse, upload, and manage your private Hobbies moments',
    this.unavailableSubtitle = 'Photo Gallery is currently unavailable',
    this.onGalleryTap,
  });

  /// Whether the card is currently enabled for interaction.
  bool get _isEnabled => onGalleryTap != null;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        // Optional Section Header
        if (sectionTitle != null && sectionTitle!.isNotEmpty) ...<Widget>[
          _buildSectionHeader(context),
          const SizedBox(height: 8.0),
        ],

        // Dedicated Gallery Entry Card
        _buildEntryCard(context),
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Text(
          sectionTitle!,
          key: const Key('hobbies_gallery_entry_section_heading'),
          style: const TextStyle(
            fontSize: 16.0,
            fontWeight: FontWeight.w800,
            color: HobbiesTheme.textDark, // #0F2530 (14.5:1 contrast)
            letterSpacing: -0.3,
          ),
        ),
        if (sectionSubtitle != null && sectionSubtitle!.isNotEmpty) ...<Widget>[
          const SizedBox(height: 2.0),
          Text(
            sectionSubtitle!,
            style: const TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
              color: Color(0xFF475569), // Slate 600 (7.5:1 contrast)
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEntryCard(BuildContext context) {
    final String effectiveSubtitle =
        _isEnabled ? subtitle : unavailableSubtitle;
    final String semanticsLabel = _isEnabled
        ? '$title: $effectiveSubtitle'
        : '$title: $effectiveSubtitle (Unavailable)';

    return Semantics(
      container: true,
      button: _isEnabled,
      enabled: _isEnabled,
      label: semanticsLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('hobbies_home_gallery_entry_card'),
          onTap: onGalleryTap,
          borderRadius: BorderRadius.circular(18.0),
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 56.0),
            padding: const EdgeInsets.all(14.0),
            decoration: BoxDecoration(
              gradient: _isEnabled
                  ? const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: <Color>[Colors.white, Color(0xFFF0FDF4)],
                    )
                  : null,
              color: _isEnabled ? null : const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(18.0),
              border: Border.all(
                color: _isEnabled
                    ? const Color(0xFFD1FAE5)
                    : const Color(0xFFE2E8F0),
                width: 1.2,
              ),
              boxShadow: _isEnabled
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
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                // Recognizable Gallery Icon Container
                Container(
                  padding: const EdgeInsets.all(10.0),
                  decoration: BoxDecoration(
                    color: _isEnabled
                        ? const Color(0xFFDCFCE7)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14.0),
                  ),
                  child: Icon(
                    Icons.photo_library_outlined,
                    color: _isEnabled
                        ? const Color(0xFF064E3B) // 9.7:1 contrast on #DCFCE7
                        : const Color(0xFF64748B), // 4.7:1 contrast on #F1F5F9
                    size: 24.0,
                  ),
                ),
                const SizedBox(width: 14.0),

                // Title and Descriptive Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15.0,
                          fontWeight: FontWeight.w700,
                          color: HobbiesTheme.textDark, // #0F2530
                        ),
                      ),
                      const SizedBox(height: 2.0),
                      Text(
                        effectiveSubtitle,
                        style: TextStyle(
                          fontSize: 12.0,
                          fontWeight: FontWeight.w500,
                          color: _isEnabled
                              ? const Color(
                                  0xFF475569) // Slate 600 (7.5:1 contrast)
                              : const Color(
                                  0xFF64748B), // Slate 500 (4.7:1 contrast)
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8.0),

                // Navigation Affordance Chevron
                Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 16.0,
                  color: _isEnabled
                      ? const Color(0xFF064E3B)
                      : const Color(0xFF94A3B8),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
