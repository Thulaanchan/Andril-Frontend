import 'package:flutter/material.dart';
import '../../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../../app/themes/shared_core/typography/m2_typography.dart';
import '../../../language_selection/domain/models/app_language.dart';

/// Interactive Language Selection Card.
///
/// Displays a language option with its colored language badge, bilingual
/// title/subtitle, and interactive radio selection indicator.
class LanguageCard extends StatelessWidget {
  const LanguageCard({
    required this.language,
    required this.isSelected,
    required this.onTap,
    this.compact = false,
    super.key,
  });

  final AppLanguage language;
  final bool isSelected;
  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return AnimatedContainer(
      duration:
          reduceMotion ? Duration.zero : const Duration(milliseconds: 200),
      curve: Curves.easeInOut,
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(M2Spacing.radiusLg),
        border: Border.all(
          color: isSelected ? M2Colors.primaryTeal : M2Colors.cardBorder,
          width: isSelected ? 2.0 : 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: isSelected
                ? M2Colors.primaryTeal.withValues(alpha: 0.15)
                : Colors.black.withValues(alpha: 0.03),
            blurRadius: isSelected ? 12.0 : 6.0,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(M2Spacing.radiusLg),
          child: Padding(
            padding: compact
                ? const EdgeInsets.symmetric(
                    horizontal: M2Spacing.sm,
                    vertical: M2Spacing.xs,
                  )
                : const EdgeInsets.symmetric(
                    horizontal: M2Spacing.md,
                    vertical: M2Spacing.md,
                  ),
            child: Row(
              children: [
                // Colored Language Badge
                Container(
                  width: compact ? 44 : 52,
                  height: compact ? 44 : 52,
                  decoration: BoxDecoration(
                    gradient: language.badgeGradient,
                    borderRadius: BorderRadius.circular(M2Spacing.radiusMd),
                    boxShadow: [
                      BoxShadow(
                        color: language.badgeGradient.colors.last
                            .withValues(alpha: 0.3),
                        blurRadius: 8.0,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Text(
                      language.badgeLabel,
                      style: M2Typography.badgeText,
                    ),
                  ),
                ),
                SizedBox(width: compact ? M2Spacing.sm : M2Spacing.md),

                // Language Title and Subtitle
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        language.title,
                        style: compact
                            ? M2Typography.cardTitle.copyWith(
                                fontSize: 16,
                                height: 1.15,
                              )
                            : M2Typography.cardTitle,
                      ),
                      const SizedBox(height: M2Spacing.xxs),
                      Text(
                        language.subtitle,
                        style: compact
                            ? M2Typography.cardSubtitle.copyWith(
                                fontSize: 12,
                                height: 1.15,
                              )
                            : M2Typography.cardSubtitle,
                      ),
                    ],
                  ),
                ),
                SizedBox(width: compact ? M2Spacing.xxs : M2Spacing.xs),

                // Radio Button Indicator
                Container(
                  width: 24.0,
                  height: 24.0,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isSelected
                          ? M2Colors.primaryTeal
                          : const Color(0xFF94A3B8),
                      width: 2.0,
                    ),
                  ),
                  child: Center(
                    child: AnimatedContainer(
                      duration: reduceMotion
                          ? Duration.zero
                          : const Duration(milliseconds: 180),
                      width: isSelected ? 12.0 : 0.0,
                      height: isSelected ? 12.0 : 0.0,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: M2Colors.primaryTeal,
                      ),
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
