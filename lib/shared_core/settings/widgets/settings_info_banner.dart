import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';

/// Reusable notice / advisory banner used in SET-01, SET-02, SET-03, and SET-04.
/// Displays an icon in a circle or square alongside informational text.
class SettingsInfoBanner extends StatelessWidget {
  const SettingsInfoBanner({
    super.key,
    required this.icon,
    required this.message,
    this.iconColor,
  });

  final IconData icon;
  final String message;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final effectiveIconColor = iconColor ??
        (isDark ? Theme.of(context).colorScheme.primary : M2Colors.primaryTeal);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: isDark
            ? Theme.of(context).colorScheme.surfaceContainerHighest.withValues(alpha: 0.5)
            : const Color(0xFFE6F7F5),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isDark
              ? Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.5)
              : const Color(0xFF99F6E4),
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: effectiveIconColor.withValues(alpha: 0.12),
            ),
            child: Icon(
              icon,
              size: 18,
              color: effectiveIconColor,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                fontSize: 13,
                height: 1.35,
                fontWeight: FontWeight.w400,
                color: isDark
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : const Color(0xFF1E293B),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
