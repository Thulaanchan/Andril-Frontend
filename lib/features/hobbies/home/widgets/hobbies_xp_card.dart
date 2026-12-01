import 'package:flutter/material.dart';

import '../../../../app/themes/hobbies/hobbies_theme.dart';

/// Reusable presentation component displaying the user's Hobbies XP progress.
///
/// Implements the horizontal XP card inspired by the prototype's
/// `HobbiesXpProgressCard` adhering to ANDRIL production specifications:
/// - Mint circle badge with lightning bolt icon (`Icons.bolt_rounded`).
/// - 'Hobbies XP' heading with WCAG AA compliance.
/// - Optional Level indicator badge (e.g. 'Level 4') when [level] > 0.
/// - Valid XP ratio display ('{current} / {target} XP') or 'XP Unavailable'.
/// - Accessible progress bar clamped safely between 0.0 and 1.0 without division by zero.
/// - Safe handling of null, negative, or invalid target XP values.
/// - Fluid content-driven responsive layout with zero RenderFlex overflow across viewports.
class HobbiesXpCard extends StatelessWidget {
  /// Current earned Hobbies XP points.
  ///
  /// When null or negative (< 0), the component displays 'XP Unavailable'.
  final int? currentXp;

  /// Target Hobbies XP points required for the next milestone.
  ///
  /// When null, zero (<= 0), or less than [currentXp] in an invalid threshold,
  /// division by zero is safely prevented and progress defaults to 0.0.
  final int? targetXp;

  /// Current user level in Hobbies (e.g. 1, 2, 4).
  ///
  /// When null or non-positive (<= 0), the Level badge is safely omitted
  /// rather than fabricating an unapproved level.
  final int? level;

  /// Optional callback invoked when the user activates the XP card.
  final VoidCallback? onTap;

  /// Creates a [HobbiesXpCard].
  const HobbiesXpCard({
    super.key,
    this.currentXp,
    this.targetXp,
    this.level,
    this.onTap,
  });

  /// Computes the safe progress ratio [0.0 - 1.0].
  ///
  /// Returns 0.0 if inputs are null, negative, or target <= 0.
  double get _progressFraction {
    if (currentXp == null || targetXp == null) return 0.0;
    if (currentXp! < 0 || targetXp! <= 0) return 0.0;
    return (currentXp! / targetXp!).clamp(0.0, 1.0);
  }

  /// Whether valid XP data is present.
  bool get _hasValidXpData {
    return currentXp != null &&
        targetXp != null &&
        currentXp! >= 0 &&
        targetXp! > 0;
  }

  /// Whether a valid level indicator is present.
  bool get _hasValidLevel {
    return level != null && level! > 0;
  }

  @override
  Widget build(BuildContext context) {
    final double progress = _progressFraction;
    final int progressPercent = (progress * 100).round();

    final String semanticsLabel = _hasValidXpData
        ? 'Hobbies XP Progress: $currentXp of $targetXp XP, $progressPercent percent complete'
            '${_hasValidLevel ? ", Level $level" : ""}'
        : 'Hobbies XP Progress: XP Unavailable';

    return Semantics(
      container: true,
      button: onTap != null,
      enabled: onTap != null,
      label: semanticsLabel,
      value: _hasValidXpData ? '$progressPercent%' : 'Unavailable',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('hobbies_xp_card_inkwell'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(18.0),
          child: Container(
            width: double.infinity,
            padding:
                const EdgeInsets.symmetric(horizontal: 14.0, vertical: 12.0),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(18.0),
              border: Border.all(color: const Color(0xFFD1FAE5), width: 1.0),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 10.0,
                  offset: const Offset(0.0, 3.0),
                ),
              ],
            ),
            child: LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                // Adaptive layout: On compact widths (< 320dp), scale down decorative elements
                // so the text content has maximum available horizontal clearance.
                final bool isCompact = constraints.maxWidth < 320.0;
                final double badgeSize = isCompact ? 32.0 : 38.0;
                final double iconSize = isCompact ? 20.0 : 24.0;
                final double dividerSpacing = isCompact ? 8.0 : 12.0;

                return Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: <Widget>[
                    // Soft Mint Circle with Gold/Primary Lightning Bolt
                    ExcludeSemantics(
                      child: Container(
                        width: badgeSize,
                        height: badgeSize,
                        decoration: const BoxDecoration(
                          color: Color(0xFFDCFCE7),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: Icon(
                            Icons.bolt_rounded,
                            size: iconSize,
                            color: const Color(0xFF064E3B),
                          ),
                        ),
                      ),
                    ),
                    SizedBox(width: isCompact ? 6.0 : 10.0),

                    // Vertical Divider
                    ExcludeSemantics(
                      child: Container(
                        width: 1.0,
                        height: 30.0,
                        color: const Color(0xFFE2E8F0),
                      ),
                    ),
                    SizedBox(width: dividerSpacing),

                    // Main Content Column
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          // Top Content: Heading, Level badge, and XP Counter
                          // Direct Wrap allows all 3 items (Title, Level Pill, XP Counter)
                          // to reflow independently on 1, 2, or 3 lines without overflowing!
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6.0,
                            runSpacing: 4.0,
                            children: <Widget>[
                              // 1. Hobbies XP Title
                              const Text(
                                'Hobbies XP',
                                style: TextStyle(
                                  fontSize: 14.0,
                                  fontWeight: FontWeight.w800,
                                  color:
                                      HobbiesTheme.textDark, // #0F2530 (14.5:1)
                                  letterSpacing: -0.2,
                                ),
                              ),

                              // 2. Optional Level Badge
                              if (_hasValidLevel)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 7.0,
                                    vertical: 2.0,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFDCFCE7),
                                    borderRadius: BorderRadius.circular(10.0),
                                    border: Border.all(
                                      color: const Color(0xFFA7F3D0),
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Text(
                                    'Level $level',
                                    key: const Key(
                                        'hobbies_xp_card_level_badge'),
                                    style: const TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w800,
                                      fontStyle: FontStyle.italic,
                                      color:
                                          Color(0xFF064E3B), // 9.7:1 contrast
                                    ),
                                  ),
                                ),

                              // 3. XP Counter: '{current} / {target} XP' or 'XP Unavailable'
                              Text(
                                _hasValidXpData
                                    ? '$currentXp / $targetXp XP'
                                    : 'XP Unavailable',
                                key: const Key('hobbies_xp_card_counter'),
                                style: TextStyle(
                                  fontSize: 12.0,
                                  fontWeight: FontWeight.w800,
                                  color: _hasValidXpData
                                      ? const Color(0xFF064E3B)
                                      : const Color(
                                          0xFF475569), // 7.5:1 contrast
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 8.0),

                          // Accessible Progress Bar
                          ExcludeSemantics(
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(4.0),
                              child: Container(
                                height: 7.0,
                                width: double.infinity,
                                color: const Color(0xFFE2E8F0),
                                child: FractionallySizedBox(
                                  alignment: Alignment.centerLeft,
                                  widthFactor: progress,
                                  child: const DecoratedBox(
                                    decoration: BoxDecoration(
                                      borderRadius: BorderRadius.all(
                                          Radius.circular(4.0)),
                                      gradient: LinearGradient(
                                        colors: <Color>[
                                          Color(0xFF0369A1), // Sky 700
                                          Color(0xFF0891B2), // Cyan 600
                                          Color(0xFF16A34A), // Emerald 600
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
