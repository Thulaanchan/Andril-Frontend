import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';

/// Shared lightweight animation timings for the Hobbies module (FE-04).
///
/// Always respects [MediaQuery.disableAnimationsOf] reduced-motion preferences
/// and skips animations immediately when authorization is revoked.
abstract final class HobbiesMotion {
  const HobbiesMotion._();

  static const Duration fast = Duration(milliseconds: 120);
  static const Duration standard = Duration(milliseconds: 200);
  static const Duration transition = Duration(milliseconds: 240);

  static Duration accessible(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}

/// Smooth state switcher that drops transition durations to zero under reduced
/// motion or when authorization has been revoked.
class HobbiesAnimatedStateSwitcher extends StatelessWidget {
  const HobbiesAnimatedStateSwitcher({
    super.key,
    required this.child,
    this.isAuthorized = true,
    this.duration = HobbiesMotion.standard,
  });

  final Widget child;
  final bool isAuthorized;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final Duration effectiveDuration = isAuthorized
        ? HobbiesMotion.accessible(context, duration)
        : Duration.zero;
    return AnimatedSwitcher(
      duration: effectiveDuration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      child: child,
    );
  }
}

/// Consistent Hobies 2.0 white surface card with optional subtle press scale.
class HobbiesSurfaceCard extends StatefulWidget {
  const HobbiesSurfaceCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16.0),
    this.margin = EdgeInsets.zero,
    this.backgroundColor = HobbiesTheme.cardSurface,
    this.borderColor = const Color(0xFFD1FAE5),
    this.borderRadius = 18.0,
    this.onTap,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;
  final Color backgroundColor;
  final Color borderColor;
  final double borderRadius;
  final VoidCallback? onTap;

  @override
  State<HobbiesSurfaceCard> createState() => _HobbiesSurfaceCardState();
}

class _HobbiesSurfaceCardState extends State<HobbiesSurfaceCard> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (_pressed == value || widget.onTap == null) return;
    setState(() => _pressed = value);
  }

  @override
  Widget build(BuildContext context) {
    final Duration duration =
        HobbiesMotion.accessible(context, HobbiesMotion.fast);

    Widget content = Container(
      margin: widget.margin,
      decoration: BoxDecoration(
        color: widget.backgroundColor,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        border: Border.all(color: widget.borderColor),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 12.0,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(widget.borderRadius),
        child: InkWell(
          borderRadius: BorderRadius.circular(widget.borderRadius),
          onTap: widget.onTap,
          onHighlightChanged: _setPressed,
          child: Padding(
            padding: widget.padding,
            child: widget.child,
          ),
        ),
      ),
    );

    if (widget.onTap != null) {
      content = AnimatedScale(
        scale: _pressed ? 0.985 : 1.0,
        duration: duration,
        curve: Curves.easeOutCubic,
        child: content,
      );
    }
    return content;
  }
}

/// Shared fail-closed status notice card for unavailable, error, or denied states.
class HobbiesStatusNoticeCard extends StatelessWidget {
  const HobbiesStatusNoticeCard({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.iconColor = HobbiesColors.primary,
    this.actionLabel,
    this.onAction,
    this.actionKey,
  });

  final IconData icon;
  final String title;
  final String message;
  final Color iconColor;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440.0),
          child: HobbiesSurfaceCard(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 60.0,
                  height: 60.0,
                  decoration: BoxDecoration(
                    color: iconColor.withValues(alpha: 0.12),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(icon, size: 30.0, color: iconColor),
                ),
                const SizedBox(height: 14.0),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18.0,
                    fontWeight: FontWeight.w800,
                    color: HobbiesTheme.textDark,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8.0),
                Text(
                  message,
                  style: const TextStyle(
                    fontSize: 13.0,
                    color: HobbiesTheme.textSecondary,
                    height: 1.4,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (actionLabel != null && onAction != null) ...<Widget>[
                  const SizedBox(height: 16.0),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48.0),
                    child: FilledButton(
                      key: actionKey,
                      onPressed: onAction,
                      child: Text(actionLabel!),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
