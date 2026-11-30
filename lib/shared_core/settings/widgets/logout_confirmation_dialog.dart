import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';
import '../localization/settings_localizations.dart';
import 'settings_components.dart';

/// Screen SET-08 — Logout Confirmation Dialog.
///
/// Implements the finalized logout confirmation dialog:
/// - Prompts user before terminating the authenticated session.
/// - Outlines consequence (need to sign in again).
/// - Provides distinct Cancel and Log Out actions.
class LogoutConfirmationDialog extends StatelessWidget {
  const LogoutConfirmationDialog({
    super.key,
    required this.strings,
    required this.onConfirm,
  });

  final SettingsLocalizations strings;
  final VoidCallback onConfirm;

  static Future<bool?> show(
    BuildContext context, {
    required SettingsLocalizations strings,
    required VoidCallback onConfirm,
  }) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => LogoutConfirmationDialog(
        strings: strings,
        onConfirm: () {
          Navigator.of(ctx).pop(true);
          onConfirm();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final surfaceColor = SettingsStyle.surface(context);

    return Dialog(
      backgroundColor: surfaceColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Warning Icon Container
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: isDark
                      ? const Color(0xFF3B1E22)
                      : const Color(0xFFFEE2E2),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.logout_rounded,
                  color: Color(0xFFEF4444),
                  size: 28,
                ),
              ),
              const SizedBox(height: M2Spacing.md),

              // Title
              Text(
                strings.logoutConfirmTitle,
                textAlign: TextAlign.center,
                style: M2Typography.cardTitle.copyWith(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: SettingsStyle.text(context),
                ),
              ),
              const SizedBox(height: M2Spacing.sm),

              // Message
              Text(
                strings.logoutConfirmMessage,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 14,
                  height: 1.4,
                  color: isDark
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : const Color(0xFF64748B),
                ),
              ),
              const SizedBox(height: M2Spacing.xl),

              // Action Buttons (Cancel / Log Out)
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      key: const ValueKey('logout-cancel-button'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        side: BorderSide(
                          color: isDark
                              ? const Color(0xFF475569)
                              : const Color(0xFFCBD5E1),
                        ),
                      ),
                      onPressed: () => Navigator.of(context).pop(false),
                      child: Text(
                        strings.cancel,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: isDark ? Colors.white : const Color(0xFF334155),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: M2Spacing.sm),
                  Expanded(
                    child: ElevatedButton(
                      key: const ValueKey('logout-confirm-button'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFEF4444),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      onPressed: onConfirm,
                      child: Text(
                        strings.confirmLogout,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
