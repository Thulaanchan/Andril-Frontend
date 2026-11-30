import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';

abstract final class SettingsStyle {
  static const background = Color(0xFFF1F1F1);
  static const ink = Color(0xFF111111);
  static const muted = Color(0xFF626262);
  static const destructive = Color(0xFFBD3535);
  static const radius = BorderRadius.all(Radius.circular(18));
  static Color text(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.onSurface
          : ink;
  static Color surface(BuildContext context) =>
      Theme.of(context).brightness == Brightness.dark
          ? Theme.of(context).colorScheme.surfaceContainer
          : Colors.white;
}

class SettingsHeader extends StatelessWidget implements PreferredSizeWidget {
  const SettingsHeader(
      {super.key, required this.title, required this.backLabel});
  final String title;
  final String backLabel;

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) => AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        centerTitle: true,
        toolbarHeight: 64,
        leading: IconButton(
          tooltip: backLabel,
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: M2Colors.primaryTeal, size: 23),
          onPressed: Navigator.of(context).canPop()
              ? () => Navigator.of(context).maybePop()
              : null,
        ),
        title: Text(title,
            style: M2Typography.cardTitle
                .copyWith(fontSize: 23, color: SettingsStyle.text(context))),
      );
}

class SettingsSection extends StatelessWidget {
  const SettingsSection({super.key, this.title, required this.children});
  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: M2Spacing.lg),
        child:
            Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          if (title != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 10),
              child: Semantics(
                  header: true,
                  child: Text(title!,
                      style: M2Typography.infoText.copyWith(
                          fontSize: 14,
                          color: Theme.of(context).brightness == Brightness.dark
                              ? Theme.of(context).colorScheme.onSurfaceVariant
                              : SettingsStyle.muted))),
            ),
          Material(
              color: SettingsStyle.surface(context),
              borderRadius: SettingsStyle.radius,
              clipBehavior: Clip.antiAlias,
              child: Column(children: children)),
        ]),
      );
}

class SettingsTile extends StatelessWidget {
  const SettingsTile(
      {super.key,
      required this.title,
      this.icon,
      this.leading,
      this.value,
      this.subtitle,
      this.onPressed,
      this.unavailableHint,
      this.destructive = false,
      this.centered = false});
  final String title;
  final IconData? icon;
  final Widget? leading;
  final String? value;
  final String? subtitle;
  final VoidCallback? onPressed;
  final String? unavailableHint;
  final bool destructive;
  final bool centered;

  @override
  Widget build(BuildContext context) {
    final color = destructive
        ? (Theme.of(context).brightness == Brightness.dark
            ? Theme.of(context).colorScheme.error
            : SettingsStyle.destructive)
        : SettingsStyle.text(context);
    final stackValue = MediaQuery.sizeOf(context).width < 360 ||
        MediaQuery.textScalerOf(context).scale(18) > 25;
    return Semantics(
        button: true,
        label: title,
        value: value,
        hint: unavailableHint,
        enabled: onPressed != null,
        excludeSemantics: true,
        child: InkWell(
          onTap: onPressed,
          child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 50),
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                child: Row(
                    mainAxisAlignment: centered
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.start,
                    children: [
                      if (icon != null || leading != null) ...[
                        Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                                color: Theme.of(context).brightness ==
                                        Brightness.dark
                                    ? Theme.of(context)
                                        .colorScheme
                                        .surfaceContainerHighest
                                    : const Color(0xFFF1F1F1),
                                borderRadius: BorderRadius.circular(
                                    M2Spacing.radiusSm + 2)),
                            child:
                                leading ?? Icon(icon, size: 27, color: color)),
                        const SizedBox(width: M2Spacing.md),
                      ],
                      Flexible(
                          fit: centered ? FlexFit.loose : FlexFit.tight,
                          child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(title,
                                    style: M2Typography.cardTitle.copyWith(
                                        fontSize: 18,
                                        fontWeight: FontWeight.w600,
                                        color: color)),
                                if (subtitle != null)
                                  Text(subtitle!,
                                      style: M2Typography.cardSubtitle),
                                if (value != null && stackValue)
                                  Text(value!,
                                      style: TextStyle(
                                          fontSize: 16,
                                          color: Theme.of(context)
                                              .colorScheme
                                              .onSurfaceVariant)),
                              ])),
                      if (value != null && !stackValue) ...[
                        const SizedBox(width: 8),
                        ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 124),
                            child: Text(value!,
                                style: TextStyle(
                                    fontSize: 16,
                                    color: Theme.of(context)
                                        .colorScheme
                                        .onSurfaceVariant)))
                      ],
                      if (!centered) ...[
                        const SizedBox(width: 8),
                        Icon(Icons.chevron_right,
                            size: 24,
                            color:
                                Theme.of(context).colorScheme.onSurfaceVariant)
                      ],
                    ]),
              )),
        ));
  }
}

/// Native vector silhouette matching the approved crown rather than a medal.
class SettingsCrownIcon extends StatelessWidget {
  const SettingsCrownIcon({super.key, required this.color});
  final Color color;
  @override
  Widget build(BuildContext context) => Center(
      child: SizedBox.square(
          dimension: 27, child: CustomPaint(painter: _CrownPainter(color))));
}

class _CrownPainter extends CustomPainter {
  const _CrownPainter(this.color);
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..moveTo(3, 7)
      ..lineTo(8, 12)
      ..lineTo(13.5, 3)
      ..lineTo(19, 12)
      ..lineTo(24, 7)
      ..lineTo(22, 23)
      ..lineTo(5, 23)
      ..close();
    canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8
          ..strokeJoin = StrokeJoin.round);
  }

  @override
  bool shouldRepaint(_CrownPainter oldDelegate) => oldDelegate.color != color;
}
