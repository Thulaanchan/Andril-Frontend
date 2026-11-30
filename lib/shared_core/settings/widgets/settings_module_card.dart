import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';
import 'settings_components.dart';

/// Module card representing Learning, Hobbies, or Social in SET-01 Manage Modules.
class SettingsModuleCard extends StatelessWidget {
  const SettingsModuleCard({
    super.key,
    required this.title,
    required this.description,
    required this.icon,
    required this.iconColor,
    required this.iconBgColor,
    required this.statusLabel,
    required this.statusTextColor,
    required this.statusBgColor,
    required this.isActive,
    required this.onToggle,
    this.onTap,
  });

  final String title;
  final String description;
  final IconData icon;
  final Color iconColor;
  final Color iconBgColor;
  final String statusLabel;
  final Color statusTextColor;
  final Color statusBgColor;
  final bool isActive;
  final ValueChanged<bool> onToggle;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = SettingsStyle.surface(context);
    final textCol = SettingsStyle.text(context);

    return Material(
      color: cardBg,
      borderRadius: SettingsStyle.radius,
      clipBehavior: Clip.antiAlias,
      elevation: isDark ? 0 : 1,
      shadowColor: Colors.black.withValues(alpha: 0.04),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Module Icon in rounded square
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: isDark
                      ? Theme.of(context).colorScheme.surfaceContainerHighest
                      : iconBgColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: iconColor, size: 26),
              ),
              const SizedBox(width: 14),

              // Title, Description, and Status Badge
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      style: M2Typography.cardTitle.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: textCol,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      description,
                      style: TextStyle(
                        fontSize: 12.5,
                        height: 1.3,
                        color: isDark
                            ? Theme.of(context).colorScheme.onSurfaceVariant
                            : const Color(0xFF64748B),
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Status Badge pill
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: isDark
                            ? statusBgColor.withValues(alpha: 0.2)
                            : statusBgColor,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        statusLabel,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: statusTextColor,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),

              // Switch Toggle
              Semantics(
                label: '$title module status',
                value: isActive ? 'Active' : 'Inactive',
                child: Switch(
                  value: isActive,
                  onChanged: onToggle,
                  activeThumbColor: M2Colors.primaryTeal,
                  activeTrackColor: M2Colors.primaryTeal.withValues(alpha: 0.35),
                  inactiveThumbColor: const Color(0xFFE2E8F0),
                  inactiveTrackColor: isDark
                      ? const Color(0xFF334155)
                      : const Color(0xFFCBD5E1),
                ),
              ),
              const SizedBox(width: 4),

              // Trailing chevron
              Icon(
                Icons.chevron_right,
                size: 22,
                color: isDark
                    ? Theme.of(context).colorScheme.onSurfaceVariant
                    : const Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
