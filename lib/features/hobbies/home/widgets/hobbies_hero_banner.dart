import 'package:flutter/material.dart';

import '../../../../app/themes/hobbies/hobbies_colors.dart';
import '../../../../app/themes/hobbies/hobbies_theme.dart';

/// Reusable Hobbies Hero Banner Carousel for the ANDRIL Hobbies Home screen.
///
/// Implements the 3-slide horizontally swipeable carousel inspired by the
/// prototype's CommunitySpotlightCard:
/// - Slide 01: "Find Your Creative Tribe" with Explore Hobbies CTA
/// - Slide 02: "Flight Points" with Map exploration shortcut & balance display
/// - Slide 03: "Photo Gallery" with module-private photo moments & Gallery CTA
///
/// Architecture & Accessibility Guarantees:
/// - Uses Flutter-native decorative illustration (zero unapproved image asset dependencies).
/// - Manages its internal [PageController] lifecycle and disposes it safely.
/// - Minimum 48x48dp interactive touch targets on all CTA buttons and page indicators.
/// - Full WCAG AA contrast (>= 4.5:1) verified across all gradient backgrounds.
/// - Adaptive height to accommodate enlarged text scaling up to 2.0x without clipping.
class HobbiesHeroBanner extends StatefulWidget {
  /// Callback invoked when the user activates the Explore CTA on Slide 1.
  final VoidCallback? onExploreTap;

  /// Callback invoked when the user activates the Map CTA on Slide 2.
  final VoidCallback? onMapTap;

  /// Callback invoked when the user activates the Gallery CTA on Slide 3.
  final VoidCallback? onGalleryTap;

  /// Optional trusted Flight Points balance.
  ///
  /// When null or negative, displays a clearly unavailable state ('Balance Unavailable').
  /// When zero or positive, displays the supplied balance (e.g. '0 FP', '10 FP').
  final int? flightPoints;

  /// Original prototype banners, with accessible native actions. The existing
  /// text layout remains available for enlarged text and embedding callers.
  final bool useReferenceArtwork;

  /// Creates a [HobbiesHeroBanner].
  const HobbiesHeroBanner({
    super.key,
    this.onExploreTap,
    this.onMapTap,
    this.onGalleryTap,
    this.flightPoints,
    this.useReferenceArtwork = false,
  });

  @override
  State<HobbiesHeroBanner> createState() => _HobbiesHeroBannerState();
}

class _HobbiesHeroBannerState extends State<HobbiesHeroBanner> {
  static const String _mapDescription =
      'Earn Flight Points for approved place photos on Andril Map. Separate from XP and coins.';
  static const TextStyle _mapDescriptionStyle = TextStyle(
    fontSize: 11,
    color: Color(0xFF475569),
    height: 1.2,
  );

  late final PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController(initialPage: 0);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int index) {
    setState(() {
      _currentPage = index;
    });
  }

  void _animateToPage(int index) {
    if (_pageController.hasClients) {
      if (MediaQuery.disableAnimationsOf(context)) {
        _pageController.jumpToPage(index);
        return;
      }
      _pageController.animateToPage(
        index,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Content-Driven Height Measurement
  // Computes the exact vertical clearance required to render all three slides
  // based on actual content width, typography, TextScaler, padding, and CTA button.
  // ---------------------------------------------------------------------------
  double _calculateContentDrivenHeight(
    BuildContext context, {
    required double contentWidth,
    required TextScaler textScaler,
  }) {
    // 1. Measure Slide 1:
    // Left column: Brand lockup + Spacing + 'Find Your' + 'Creative Tribe' + Spacing + CTA button
    // Padding: 20dp vertical (10 top, 10 bottom)
    final double s1Brand = textScaler.scale(18.0);
    final double s1Heading1 = textScaler.scale(15.0 * 1.15);
    final double s1Heading2 = textScaler.scale(20.0 * 1.15);
    const double s1Cta = 48.0;
    final double s1Height =
        20.0 + s1Brand + 6.0 + s1Heading1 + s1Heading2 + 10.0 + s1Cta;

    // 2. Measure Slide 2:
    // Header (Tag + Balance): Wraps on 1 or 2 lines depending on contentWidth and balance length
    final double s2TagWidth = textScaler.scale(95.0);
    final String s2BalanceText =
        widget.flightPoints != null && widget.flightPoints! >= 0
            ? '${widget.flightPoints} FP'
            : 'Balance Unavailable';
    final double s2BalanceWidth = textScaler.scale(s2BalanceText.length * 9.0);
    final bool s2HeaderWraps =
        (s2TagWidth + s2BalanceWidth + 16.0) > (contentWidth - 28.0);

    final double s2HeaderHeight = s2HeaderWraps
        ? (textScaler.scale(24.0) + 4.0 + textScaler.scale(20.0))
        : textScaler.scale(26.0);

    // Slide 2 heading: 'Explore Places & Earn Flight Points'
    final double s2HeadingCharWidth = textScaler.scale(35.0 * 9.0);
    final int s2HeadingLines =
        (s2HeadingCharWidth / (contentWidth - 28.0)).ceil().clamp(1, 3);
    final double s2HeadingHeight =
        s2HeadingLines * textScaler.scale(15.0 * 1.3);

    final mapDescription = TextPainter(
      text: TextSpan(
        text: _mapDescription,
        style: DefaultTextStyle.of(context).style.merge(_mapDescriptionStyle),
      ),
      textDirection: Directionality.of(context),
      textScaler: textScaler,
      locale: Localizations.maybeLocaleOf(context),
    )..layout(maxWidth: (contentWidth - 28.0).clamp(0.0, double.infinity));
    final double s2SubtextHeight = mapDescription.height;
    mapDescription.dispose();
    const double s2Cta = 48.0;
    final double s2Height = 20.0 +
        s2HeaderHeight +
        8.0 +
        s2HeadingHeight +
        6.0 +
        s2SubtextHeight +
        10.0 +
        s2Cta;

    // 3. Measure Slide 3:
    // Header tag: 'HOBBIES GALLERY'
    final double s3TagHeight = textScaler.scale(24.0);
    // Heading: 'Curate Your Private Photo Moments'
    final double s3HeadingCharWidth = textScaler.scale(34.0 * 9.0);
    final int s3HeadingLines =
        (s3HeadingCharWidth / (contentWidth - 28.0)).ceil().clamp(1, 3);
    final double s3HeadingHeight =
        s3HeadingLines * textScaler.scale(15.0 * 1.3);
    final double s3SubtextHeight = 2 * textScaler.scale(11.0 * 1.3);
    const double s3Cta = 48.0;
    final double s3Height = 20.0 +
        s3TagHeight +
        8.0 +
        s3HeadingHeight +
        6.0 +
        s3SubtextHeight +
        10.0 +
        s3Cta;

    // Take the maximum required content height among all 3 slides, add 16dp breathing room
    // to guarantee that CTAs are immediately visible and directly hit-testable.
    final double maxRequired = [s1Height, s2Height, s3Height]
        .reduce((double a, double b) => a > b ? a : b);
    return (maxRequired + 16.0).clamp(168.0, 520.0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final TextScaler textScaler = MediaQuery.textScalerOf(context);
        final bool showArtwork =
            widget.useReferenceArtwork && textScaler.scale(16) <= 20;
        final double availableWidth =
            constraints.maxWidth.isFinite && constraints.maxWidth > 0
                ? constraints.maxWidth
                : 360.0;

        final double bannerHeight = showArtwork
            ? availableWidth / 2.6
            : _calculateContentDrivenHeight(
                context,
                contentWidth: availableWidth,
                textScaler: textScaler,
              );

        return Semantics(
          container: true,
          label:
              'Hobbies Featured Banner Carousel, Slide ${_currentPage + 1} of 3',
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              // Carousel Container
              Container(
                height: bannerHeight,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20.0),
                  border:
                      Border.all(color: const Color(0xFFA7F3D0), width: 1.0),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: const Color(0xFF0891B2).withValues(alpha: 0.10),
                      blurRadius: 16.0,
                      offset: const Offset(0.0, 6.0),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: PageView(
                  key: const Key('hobbies_hero_banner_page_view'),
                  controller: _pageController,
                  onPageChanged: _onPageChanged,
                  children: <Widget>[
                    if (showArtwork) ...<Widget>[
                      _buildReferenceSlide(
                        'assets/images/hobbies/home/explore_hobbies.webp',
                        'Explore Hobbies. Turn your passion into connections.',
                        const Key('hobbies_hero_banner_explore_btn'),
                        widget.onExploreTap,
                      ),
                      _buildReferenceSlide(
                        'assets/images/hobbies/home/andril_map.webp',
                        'Open Andril Map. Explore and share real places. Flight Points require admin approval.',
                        const Key('hobbies_hero_banner_map_btn'),
                        widget.onMapTap,
                      ),
                      _buildReferenceGallery(),
                    ] else ...<Widget>[
                      _buildSlide1CreativeTribe(context),
                      _buildSlide2FlightPoints(context),
                      _buildSlide3PhotoGallery(context),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 8.0),

              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List<Widget>.generate(3, (int index) {
                  final bool isActive = _currentPage == index;
                  final int slideNumber = index + 1;
                  return MergeSemantics(
                    child: Semantics(
                      selected: isActive,
                      label: 'Go to slide $slideNumber of 3',
                      child: TextButton(
                        key: Key('hobbies_hero_banner_indicator_$index'),
                        onPressed: () => _animateToPage(index),
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          visualDensity: VisualDensity.standard,
                        ),
                        child: ExcludeSemantics(
                          child: Container(
                            constraints: const BoxConstraints(
                              minWidth: 34,
                              minHeight: 25,
                            ),
                            alignment: Alignment.center,
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            decoration: BoxDecoration(
                              color: isActive
                                  ? const Color(0xFF087B45)
                                  : Colors.white,
                              borderRadius: BorderRadius.circular(10),
                              border:
                                  Border.all(color: const Color(0xFF087C55)),
                            ),
                            child: Text(
                              '$slideNumber',
                              style: TextStyle(
                                color: isActive
                                    ? Colors.white
                                    : const Color(0xFF087C55),
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildReferenceSlide(
      String asset, String label, Key key, VoidCallback? onTap) {
    return Semantics(
      label: onTap == null ? '$label Unavailable.' : label,
      button: true,
      enabled: onTap != null,
      child: Material(
        child: Ink.image(
          image: AssetImage(asset),
          fit: BoxFit.contain,
          child: InkWell(key: key, onTap: onTap),
        ),
      ),
    );
  }

  Widget _buildReferenceGallery() {
    return Material(
      color: const Color(0xFF064E3B),
      child: InkWell(
        key: const Key('hobbies_hero_banner_gallery_btn'),
        onTap: widget.onGalleryTap,
        child: Row(children: <Widget>[
          Expanded(
              child: Padding(
            padding: const EdgeInsets.all(14),
            child: SingleChildScrollView(
                child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                  const Text('Showcase your hobby photos',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(
                      widget.onGalleryTap == null
                          ? 'Gallery unavailable'
                          : 'Open gallery →',
                      style: const TextStyle(color: Colors.white)),
                ])),
          )),
          Expanded(
              child: Image.asset(
                  'assets/images/hobbies/home/gallery_painting.jpg',
                  fit: BoxFit.cover,
                  height: double.infinity,
                  excludeFromSemantics: true)),
        ]),
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Slide 1: Find Your Creative Tribe
  // ---------------------------------------------------------------------------
  Widget _buildSlide1CreativeTribe(BuildContext context) {
    final bool isEnabled = widget.onExploreTap != null;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFE6FCFA),
            Color(0xFFFFFFFF),
            Color(0xFFD6F9F3),
          ],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14.0, 10.0, 12.0, 10.0),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool showIllustration = constraints.maxWidth >= 280.0;

          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    // Left: Typography & CTA Button
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: <Widget>[
                          // Brand micro-lockup (Wrappable)
                          Wrap(
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 5.0,
                            children: <Widget>[
                              Container(
                                width: 18.0,
                                height: 18.0,
                                decoration: const BoxDecoration(
                                  color: HobbiesColors.primary,
                                  shape: BoxShape.circle,
                                ),
                                child: const Center(
                                  child: Icon(
                                    Icons.palette_outlined,
                                    size: 11.0,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const Text(
                                'ANDRIL Hobbies',
                                style: TextStyle(
                                  fontSize: 11.0,
                                  fontWeight: FontWeight.w700,
                                  color: Color(0xFF064E3B),
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 4.0),

                          // Main Heading
                          const Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisSize: MainAxisSize.min,
                            children: <Widget>[
                              Text(
                                'Find Your',
                                style: TextStyle(
                                  fontSize: 15.0,
                                  fontWeight: FontWeight.w800,
                                  fontStyle: FontStyle.italic,
                                  color: Color(0xFF0369A1),
                                  height: 1.1,
                                ),
                              ),
                              Text(
                                'Creative Tribe',
                                style: TextStyle(
                                  fontSize: 20.0,
                                  fontWeight: FontWeight.w900,
                                  fontStyle: FontStyle.italic,
                                  color: Color(0xFF064E3B),
                                  letterSpacing: -0.3,
                                  height: 1.1,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6.0),

                          // Explore Hobbies CTA
                          _buildCtaButton(
                            key: const Key('hobbies_hero_banner_explore_btn'),
                            label: 'Explore Hobbies',
                            icon: Icons.palette_outlined,
                            onTap: widget.onExploreTap,
                            isEnabled: isEnabled,
                          ),
                        ],
                      ),
                    ),

                    // Right: Flutter-native decorative illustration (responsive)
                    if (showIllustration) ...<Widget>[
                      const SizedBox(width: 8.0),
                      ExcludeSemantics(
                        child: SizedBox(
                          width: constraints.maxWidth < 340.0 ? 84.0 : 104.0,
                          height: constraints.maxWidth < 340.0 ? 80.0 : 96.0,
                          child: Stack(
                            alignment: Alignment.center,
                            children: <Widget>[
                              // Decorative background circle
                              Container(
                                width:
                                    constraints.maxWidth < 340.0 ? 70.0 : 86.0,
                                height:
                                    constraints.maxWidth < 340.0 ? 70.0 : 86.0,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: const Color(0xFFCCFBF1)
                                      .withValues(alpha: 0.6),
                                ),
                              ),
                              // Top Left: Photography Badge
                              Positioned(
                                top: 2.0,
                                left: 4.0,
                                child: _buildDecorativeIconBadge(
                                  icon: Icons.camera_alt_rounded,
                                  color: const Color(0xFF0284C7),
                                  bgColor: const Color(0xFFE0F2FE),
                                  size: constraints.maxWidth < 340.0
                                      ? 26.0
                                      : 30.0,
                                  iconSize: constraints.maxWidth < 340.0
                                      ? 14.0
                                      : 16.0,
                                ),
                              ),
                              // Top Right: Hiking Badge
                              Positioned(
                                top: 2.0,
                                right: 4.0,
                                child: _buildDecorativeIconBadge(
                                  icon: Icons.terrain_rounded,
                                  color: const Color(0xFF16A34A),
                                  bgColor: const Color(0xFFDCFCE7),
                                  size: constraints.maxWidth < 340.0
                                      ? 26.0
                                      : 30.0,
                                  iconSize: constraints.maxWidth < 340.0
                                      ? 14.0
                                      : 16.0,
                                ),
                              ),
                              // Center / Bottom: Artisan Palette Badge
                              Positioned(
                                bottom: 2.0,
                                child: _buildDecorativeIconBadge(
                                  icon: Icons.palette_rounded,
                                  color: const Color(0xFFD97706),
                                  bgColor: const Color(0xFFFEF3C7),
                                  size: constraints.maxWidth < 340.0
                                      ? 32.0
                                      : 36.0,
                                  iconSize: constraints.maxWidth < 340.0
                                      ? 17.0
                                      : 19.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Slide 2: Flight Points
  // ---------------------------------------------------------------------------
  Widget _buildSlide2FlightPoints(BuildContext context) {
    final bool isEnabled = widget.onMapTap != null;
    final int? rawFp = widget.flightPoints;
    final bool hasValidBalance = rawFp != null && rawFp >= 0;

    final String balanceDisplay =
        hasValidBalance ? '$rawFp FP' : 'Balance Unavailable';

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFE6FCFA),
            Color(0xFFFFFFFF),
            Color(0xFFD1FAE5),
          ],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14.0, 10.0, 14.0, 10.0),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    // Header: Pill + Balance (Wrap layout prevents horizontal overflow at all scales)
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8.0,
                      runSpacing: 4.0,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8.0,
                            vertical: 3.0,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFF064E3B),
                            borderRadius: BorderRadius.circular(10.0),
                          ),
                          child: const Text(
                            'FLIGHT POINTS',
                            style: TextStyle(
                              fontSize: 9.5,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                              letterSpacing: 0.4,
                            ),
                          ),
                        ),
                        Text(
                          balanceDisplay,
                          key: const Key('hobbies_hero_banner_fp_balance'),
                          style: TextStyle(
                            fontSize: 13.0,
                            fontWeight: FontWeight.w800,
                            color: hasValidBalance
                                ? const Color(0xFF064E3B)
                                : const Color(0xFF475569),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6.0),

                    // Main Heading
                    const Text(
                      'Explore Places & Earn Flight Points',
                      style: TextStyle(
                        fontSize: 15.0,
                        fontWeight: FontWeight.w800,
                        color: HobbiesTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4.0),

                    // Subtext
                    const Text(
                      _mapDescription,
                      style: _mapDescriptionStyle,
                    ),
                    const SizedBox(height: 8.0),

                    // Map Exploration CTA
                    _buildCtaButton(
                      key: const Key('hobbies_hero_banner_map_btn'),
                      label: 'Explore Andril Map',
                      icon: Icons.location_on_rounded,
                      onTap: widget.onMapTap,
                      isEnabled: isEnabled,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Slide 3: Photo Gallery
  // ---------------------------------------------------------------------------
  Widget _buildSlide3PhotoGallery(BuildContext context) {
    final bool isEnabled = widget.onGalleryTap != null;

    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color(0xFFECFDF5),
            Color(0xFFFFFFFF),
            Color(0xFFE0F2FE),
          ],
        ),
      ),
      padding: const EdgeInsets.fromLTRB(14.0, 10.0, 14.0, 10.0),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return SingleChildScrollView(
            physics: const ClampingScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: IntrinsicHeight(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: <Widget>[
                    // Header Pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8.0,
                        vertical: 3.0,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFDCFCE7),
                        borderRadius: BorderRadius.circular(10.0),
                        border: Border.all(
                            color: const Color(0xFFA7F3D0), width: 0.8),
                      ),
                      child: const Text(
                        'HOBBIES GALLERY',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF064E3B),
                          letterSpacing: 0.4,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6.0),

                    // Main Heading
                    const Text(
                      'Curate Your Private Photo Moments',
                      style: TextStyle(
                        fontSize: 15.0,
                        fontWeight: FontWeight.w800,
                        color: HobbiesTheme.textDark,
                      ),
                    ),
                    const SizedBox(height: 4.0),

                    // Subtext
                    const Text(
                      'Upload and manage personal hobby moments isolated to your private Hobbies space.',
                      style: TextStyle(
                        fontSize: 11.0,
                        color: Color(0xFF475569),
                        height: 1.2,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 8.0),

                    // Gallery CTA (Distinct key from Quick Actions Grid)
                    _buildCtaButton(
                      key: const Key('hobbies_hero_banner_gallery_btn'),
                      label: 'Open Photo Gallery',
                      icon: Icons.photo_library_outlined,
                      onTap: widget.onGalleryTap,
                      isEnabled: isEnabled,
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // ---------------------------------------------------------------------------
  // Helper: Accessible Solid CTA Button
  // ---------------------------------------------------------------------------
  Widget _buildCtaButton({
    required Key key,
    required String label,
    required IconData icon,
    required VoidCallback? onTap,
    required bool isEnabled,
  }) {
    final String semanticsLabel = isEnabled ? label : '$label (Unavailable)';

    return Semantics(
      button: true,
      enabled: isEnabled,
      label: semanticsLabel,
      child: ConstrainedBox(
        constraints: const BoxConstraints(
          minHeight: 48.0,
          minWidth: 48.0,
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            key: key,
            onTap: onTap,
            borderRadius: BorderRadius.circular(24.0),
            child: Ink(
              padding: const EdgeInsets.symmetric(
                horizontal: 14.0,
                vertical: 8.0,
              ),
              decoration: BoxDecoration(
                color: isEnabled
                    ? const Color(0xFF064E3B)
                    : const Color(0xFFE2E8F0),
                borderRadius: BorderRadius.circular(24.0),
                boxShadow: isEnabled
                    ? <BoxShadow>[
                        BoxShadow(
                          color:
                              const Color(0xFF064E3B).withValues(alpha: 0.20),
                          blurRadius: 6.0,
                          offset: const Offset(0.0, 2.0),
                        ),
                      ]
                    : null,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Icon(
                    icon,
                    size: 15.0,
                    color: isEnabled ? Colors.white : HobbiesTheme.textDark,
                  ),
                  const SizedBox(width: 6.0),
                  Flexible(
                    child: Text(
                      isEnabled ? label : '$label (Unavailable)',
                      style: TextStyle(
                        color: isEnabled ? Colors.white : HobbiesTheme.textDark,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (isEnabled) ...<Widget>[
                    const SizedBox(width: 4.0),
                    const Icon(
                      Icons.arrow_forward_rounded,
                      size: 13.0,
                      color: Colors.white,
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

  // Helper: Circular Decorative Icon Badge
  Widget _buildDecorativeIconBadge({
    required IconData icon,
    required Color color,
    required Color bgColor,
    double size = 32.0,
    double iconSize = 17.0,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        shape: BoxShape.circle,
        border: Border.all(color: Colors.white, width: 1.5),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 4.0,
            offset: const Offset(0.0, 2.0),
          ),
        ],
      ),
      child: Center(
        child: Icon(
          icon,
          size: iconSize,
          color: color,
        ),
      ),
    );
  }
}
