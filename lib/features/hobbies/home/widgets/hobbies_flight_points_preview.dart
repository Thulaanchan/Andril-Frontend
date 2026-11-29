import 'package:flutter/material.dart';

/// Reusable presentation component displaying the user's Flight Points balance preview.
///
/// Implements the independent Flight Points preview card inspired by the prototype's
/// `FlightPointsPreviewCard` adhering to ANDRIL production specifications:
/// - Independent preview: strictly segregated from XP and coins (no conversion).
/// - Flight Points heading with travel airplane icon (`Icons.flight_takeoff_rounded`).
/// - Displays supplied points ('{balance} Flight Points' or '0 FP') or 'Balance Unavailable'.
/// - Respects business rules: null or negative balance displays unavailable state.
/// - Minimum 4.5:1 contrast across all text elements on its soft sky background.
/// - Fully responsive card/capsule layout with zero RenderFlex overflow.
class HobbiesFlightPointsPreview extends StatelessWidget {
  /// Trusted Flight Points balance.
  ///
  /// When null or negative (< 0), displays 'Balance Unavailable'.
  /// When non-negative (>= 0), displays the supplied balance.
  final int? flightPoints;

  /// Optional callback invoked when the user activates the preview.
  final VoidCallback? onTap;

  /// Creates a [HobbiesFlightPointsPreview].
  const HobbiesFlightPointsPreview({
    super.key,
    this.flightPoints,
    this.onTap,
  });

  /// Whether the supplied balance is non-negative and valid.
  bool get _hasValidBalance => flightPoints != null && flightPoints! >= 0;

  @override
  Widget build(BuildContext context) {
    final String balanceText = _hasValidBalance
        ? '$flightPoints Flight Points'
        : 'Balance Unavailable';

    final String semanticsLabel = _hasValidBalance
        ? 'Hobbies Flight Points: $flightPoints Flight Points'
        : 'Hobbies Flight Points: Balance Unavailable';

    return Semantics(
      container: true,
      button: onTap != null,
      enabled: onTap != null,
      label: semanticsLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          key: const Key('hobbies_flight_points_preview_inkwell'),
          onTap: onTap,
          borderRadius: BorderRadius.circular(16.0),
          child: Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 14.0, vertical: 10.0),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4), // Soft Mint / Light Emerald
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(
                color: const Color(0xFFA7F3D0), // Emerald 200 border
                width: 1.0,
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF064E3B).withValues(alpha: 0.04),
                  blurRadius: 8.0,
                  offset: const Offset(0.0, 2.0),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                // Travel airplane icon badge
                Container(
                  width: 30.0,
                  height: 30.0,
                  decoration: const BoxDecoration(
                    color: Color(0xFFDCFCE7),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.flight_takeoff_rounded,
                      size: 16.0,
                      color: Color(0xFF064E3B), // 9.7:1 contrast
                    ),
                  ),
                ),
                const SizedBox(width: 8.0),

                // Flight Points Balance text
                Flexible(
                  child: Text(
                    balanceText,
                    key: const Key('hobbies_flight_points_preview_balance'),
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: _hasValidBalance
                          ? const Color(0xFF064E3B) // Emerald 900 (9.7:1)
                          : const Color(0xFF475569), // Slate 600 (7.5:1)
                      letterSpacing: 0.2,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
