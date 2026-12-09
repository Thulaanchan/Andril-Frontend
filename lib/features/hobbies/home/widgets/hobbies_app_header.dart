import 'package:flutter/material.dart';

import '../../../../app/themes/hobbies/hobbies_theme.dart';
import '../../../../app/themes/hobbies/hobbies_typography.dart';

/// Reusable branded application header for the ANDRIL Hobbies module.
///
/// Implements the official masthead featuring the registered black ANDRIL
/// monogram logo, "Andril" brand wordmark, "Hobbies" module identity pill,
/// and notification bell action with bounded unread count badging.
///
/// Design & Architecture Invariants:
/// - Presentation-only: Receives all dynamic values via constructor parameters.
/// - Does not initiate API calls or navigate to guessed routes.
/// - Does not expose cross-module state or hardcode fabricated defaults.
/// - Reuses the scaffold's wave background; does not draw duplicate waves.
/// - Preserves accessible minimum 48x48dp touch targets on interactive controls.
class HobbiesAppHeader extends StatelessWidget {
  /// Production registered asset path for the official ANDRIL black logo.
  static const String logoAssetPath = 'assets/branding/andril_black_logo.png';

  /// Brand title displayed beside the logo. Defaults to 'Andril'.
  final String title;

  /// Module identity pill text. Defaults to 'Hobbies'.
  final String modulePill;

  /// Optional unread notifications count.
  ///
  /// When null, zero, or negative, the unread badge is completely hidden.
  /// When positive, displays the count up to 99, or '99+' when exceeding 99.
  final int? unreadNotificationsCount;

  /// Optional callback invoked when the notification action is activated.
  ///
  /// When null, renders a non-interactive button with explicit disabled semantics.
  final VoidCallback? onNotificationTap;

  final VoidCallback? onSettingsTap;

  /// Whether to render dark foreground elements (for light canvas surfaces)
  /// or light/white foreground elements (for the teal wave header background).
  ///
  /// Defaults to false (white foreground suited for the wave header).
  final bool useDarkForeground;

  /// Optional custom padding for the header container.
  final EdgeInsetsGeometry padding;

  /// Creates a [HobbiesAppHeader].
  const HobbiesAppHeader({
    super.key,
    this.title = 'Andril',
    this.modulePill = 'Hobbies',
    this.unreadNotificationsCount,
    this.onNotificationTap,
    this.onSettingsTap,
    this.useDarkForeground = false,
    this.padding = const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
  });

  @override
  Widget build(BuildContext context) {
    final bool isNotificationEnabled = onNotificationTap != null;

    // Determine color tokens based on background luminance mode
    final Color titleColor =
        useDarkForeground ? HobbiesTheme.textDark : Colors.white;

    final Color pillBg = useDarkForeground
        ? const Color(0xFFDCFCE7)
        : Colors.white.withValues(alpha: 0.22);

    final Color pillBorder = useDarkForeground
        ? const Color(0xFFA7F3D0)
        : Colors.white.withValues(alpha: 0.40);

    final Color pillTextColor =
        useDarkForeground ? HobbiesTheme.textDark : Colors.white;

    final Color bellBg = useDarkForeground
        ? (isNotificationEnabled
            ? Colors.white.withValues(alpha: 0.85)
            : const Color(0xFFF1F5F9))
        : (isNotificationEnabled
            ? Colors.white.withValues(alpha: 0.18)
            : Colors.white.withValues(alpha: 0.08));

    final Color bellIconColor = useDarkForeground
        ? (isNotificationEnabled
            ? HobbiesTheme.textDark
            : const Color(0xFF94A3B8))
        : (isNotificationEnabled
            ? Colors.white
            : Colors.white.withValues(alpha: 0.50));

    // Formatted bounded unread count
    final String? badgeText = _formatUnreadCount(unreadNotificationsCount);

    final String notificationSemanticsLabel = isNotificationEnabled
        ? (badgeText != null
            ? 'Notifications, $badgeText unread'
            : 'Notifications')
        : (badgeText != null
            ? 'Notifications (Unavailable), $badgeText unread'
            : 'Notifications (Unavailable)');

    return SafeArea(
      bottom: false,
      child: Padding(
        padding: padding,
        child: Row(
          children: <Widget>[
            // Official ANDRIL Monogram Logo Slot
            Semantics(
              label: 'ANDRIL logo',
              image: true,
              child: Container(
                key: const Key('hobbies_app_header_logo'),
                width: 36.0,
                height: 36.0,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.12),
                      blurRadius: 8.0,
                      offset: const Offset(0.0, 2.0),
                    ),
                  ],
                ),
                padding: const EdgeInsets.all(5.0),
                child: ClipOval(
                  child: Image.asset(
                    logoAssetPath,
                    fit: BoxFit.contain,
                    errorBuilder: (
                      BuildContext context,
                      Object error,
                      StackTrace? stackTrace,
                    ) {
                      return const Center(
                        child: Text(
                          'A',
                          style: TextStyle(
                            color: HobbiesTheme.textDark,
                            fontWeight: FontWeight.bold,
                            fontSize: 18.0,
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ),
            ),
            const SizedBox(width: 10.0),

            // Wordmark Typography & Module Identity Pill (responsively wraps under constrained widths / enlarged text)
            Expanded(
              child: LayoutBuilder(
                builder: (BuildContext context, BoxConstraints constraints) {
                  return Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8.0,
                    runSpacing: 4.0,
                    children: <Widget>[
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxWidth: constraints.maxWidth,
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: Text(
                            title,
                            style: HobbiesTypography.screenTitle.copyWith(
                              color: titleColor,
                              fontSize: useDarkForeground ? 21.0 : 19.0,
                              fontWeight: useDarkForeground
                                  ? FontWeight.w800
                                  : FontWeight.w700,
                            ),
                            maxLines: 1,
                          ),
                        ),
                      ),
                      Container(
                        key: const Key('hobbies_app_header_module_pill'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8.0,
                          vertical: 3.0,
                        ),
                        decoration: BoxDecoration(
                          color: pillBg,
                          borderRadius: BorderRadius.circular(12.0),
                          border: Border.all(color: pillBorder, width: 1.0),
                        ),
                        child: Text(
                          modulePill,
                          style: TextStyle(
                            color: pillTextColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            letterSpacing: 0.25,
                          ),
                          maxLines: 1,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
            const SizedBox(width: 8.0),

            if (onSettingsTap != null)
              IconButton(
                key: const Key('hobbies_settings_button'),
                icon: Icon(Icons.settings_outlined, color: titleColor),
                tooltip: 'Settings',
                constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
                onPressed: onSettingsTap,
              ),

            // Notification Bell Action with Optional Bounded Badge
            Stack(
              clipBehavior: Clip.none,
              children: <Widget>[
                Semantics(
                  button: true,
                  enabled: isNotificationEnabled,
                  label: notificationSemanticsLabel,
                  child: Material(
                    color: Colors.transparent,
                    shape: const CircleBorder(),
                    child: Ink(
                      decoration: BoxDecoration(
                        color: bellBg,
                        shape: BoxShape.circle,
                      ),
                      child: IconButton(
                        key: const Key(
                          'hobbies_app_header_notifications_button',
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 48.0,
                          minHeight: 48.0,
                        ),
                        icon: Icon(
                          Icons.notifications_none_rounded,
                          color: bellIconColor,
                          size: 24.0,
                        ),
                        onPressed: onNotificationTap,
                        tooltip: isNotificationEnabled
                            ? 'Notifications'
                            : 'Notifications (Unavailable)',
                      ),
                    ),
                  ),
                ),
                if (badgeText != null)
                  Positioned(
                    top: 4.0,
                    right: 4.0,
                    child: ExcludeSemantics(
                      child: Container(
                        key: const Key('hobbies_app_header_unread_badge'),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4.0,
                          vertical: 2.0,
                        ),
                        decoration: BoxDecoration(
                          color: HobbiesTheme.errorColor,
                          borderRadius: BorderRadius.circular(10.0),
                        ),
                        constraints: const BoxConstraints(
                          minWidth: 16.0,
                          minHeight: 16.0,
                        ),
                        child: Text(
                          badgeText,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 10.0,
                            fontWeight: FontWeight.bold,
                            height: 1.1,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  /// Formats the raw unread count into bounded display text or returns null if hidden.
  static String? _formatUnreadCount(int? count) {
    if (count == null || count <= 0) {
      return null;
    }
    if (count > 99) {
      return '99+';
    }
    return count.toString();
  }
}
