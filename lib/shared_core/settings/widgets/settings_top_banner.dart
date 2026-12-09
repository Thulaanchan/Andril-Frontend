import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';
import 'settings_components.dart';

/// Reusable top banner used across all four SET-B screens.
/// Features a centered icon in a branded rounded square container,
/// an optional large title, and a centered explanatory subtitle.
class SettingsTopBanner extends StatelessWidget {
  const SettingsTopBanner({
    super.key,
    required this.icon,
    this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String? title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: isDark
                  ? Theme.of(context).colorScheme.surfaceContainerHighest
                  : const Color(0xFFE6F7F5),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark
                    ? Theme.of(context).colorScheme.outlineVariant
                    : const Color(0xFF99F6E4),
                width: 1.5,
              ),
            ),
            child: Icon(
              icon,
              size: 30,
              color: isDark
                  ? Theme.of(context).colorScheme.primary
                  : M2Colors.primaryTeal,
            ),
          ),
          if (title != null) ...[
            const SizedBox(height: M2Spacing.sm),
            Text(
              title!,
              textAlign: TextAlign.center,
              style: M2Typography.cardTitle.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: SettingsStyle.text(context),
              ),
            ),
          ],
          const SizedBox(height: 8),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.4,
              color: isDark
                  ? Theme.of(context).colorScheme.onSurfaceVariant
                  : const Color(0xFF475569),
            ),
          ),
        ],
      ),
    );
  }
}
