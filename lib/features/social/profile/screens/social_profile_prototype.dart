import 'package:flutter/material.dart';
import 'dart:math' as math;
import '../../../../app/themes/social/social_prototype_theme.dart';
export '../../../../app/themes/social/social_prototype_theme.dart';
export '../../discovery/presentation/social_discovery_scaffold.dart';

/// Source-derived presentation only. This frame grants no admission or persistence authority.
class SocialProfilePresentation {
  static ThemeData get theme {
    final base = SocialPrototypeTheme.lightTheme;
    return base.copyWith(
      textTheme: base.textTheme.apply(fontFamily: 'Roboto'),
      inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  const BorderSide(color: SocialPrototypeColors.borderLight)),
          enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide:
                  const BorderSide(color: SocialPrototypeColors.borderLight))),
      sliderTheme: const SliderThemeData(
          activeTrackColor: SocialPrototypeColors.primaryPurple,
          inactiveTrackColor: SocialPrototypeColors.borderSubtle,
          thumbColor: SocialPrototypeColors.primaryPurple,
          trackHeight: 3.5,
          thumbShape: RoundSliderThumbShape(enabledThumbRadius: 9),
          rangeThumbShape: RoundRangeSliderThumbShape(enabledThumbRadius: 9)),
      elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
              backgroundColor: SocialPrototypeColors.s01Purple,
              foregroundColor: Colors.white,
              minimumSize: const Size.fromHeight(56),
              shape: const StadiumBorder(),
              textStyle: const TextStyle(
                  fontFamily: 'Roboto',
                  fontSize: 16,
                  fontWeight: FontWeight.w700))),
    );
  }
}

class SocialProfileSetupFrame extends StatelessWidget {
  final bool preferences;
  final VoidCallback? onBack;
  final Widget body;
  const SocialProfileSetupFrame(
      {super.key, required this.body, this.onBack, this.preferences = false});
  @override
  Widget build(BuildContext context) => Theme(
      data: SocialProfilePresentation.theme,
      child: Scaffold(
          backgroundColor: SocialPrototypeColors.creamBackground,
          body: SafeArea(
              bottom: false,
              child: Column(children: [
                Padding(
                    padding:
                        EdgeInsets.fromLTRB(12, 8, 20, preferences ? 10 : 12),
                    child: Column(children: [
                      Row(
                          crossAxisAlignment: preferences
                              ? CrossAxisAlignment.start
                              : CrossAxisAlignment.center,
                          children: [
                            IconButton(
                                key: const Key('backButton'),
                                tooltip: 'Back',
                                onPressed: onBack,
                                icon: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    color: SocialPrototypeColors.s01Purple,
                                    size: 22)),
                            Expanded(
                                child: Padding(
                                    padding: EdgeInsets.only(
                                        top: preferences ? 6 : 0),
                                    child: Column(
                                        crossAxisAlignment: preferences
                                            ? CrossAxisAlignment.start
                                            : CrossAxisAlignment.center,
                                        children: [
                                          Text.rich(
                                              TextSpan(children: [
                                                TextSpan(
                                                    text: preferences
                                                        ? 'Set Your\n'
                                                        : 'Create Your ',
                                                    style: TextStyle(
                                                        fontSize: preferences
                                                            ? 26
                                                            : 24,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color:
                                                            SocialPrototypeColors
                                                                .s01Purple,
                                                        letterSpacing: -.4,
                                                        height: 1.15)),
                                                TextSpan(
                                                    text: preferences
                                                        ? 'Social Preferences'
                                                        : 'Social Profile',
                                                    style: TextStyle(
                                                        fontSize: preferences
                                                            ? 26
                                                            : 24,
                                                        fontWeight:
                                                            FontWeight.w800,
                                                        color:
                                                            SocialPrototypeColors
                                                                .copperAccent,
                                                        letterSpacing: -.4,
                                                        height: 1.15))
                                              ]),
                                              textAlign: preferences
                                                  ? TextAlign.start
                                                  : TextAlign.center),
                                          if (preferences) ...[
                                            const SizedBox(height: 6),
                                            const Text(
                                                'Choose who you discover and how others find you.',
                                                style: TextStyle(
                                                    fontSize: 14,
                                                    color: SocialPrototypeColors
                                                        .textSecondary))
                                          ],
                                        ]))),
                            if (preferences)
                              _buildHeaderGraphic()
                            else
                              const SizedBox(width: 48),
                          ]),
                      if (!preferences) ...[
                        const SizedBox(height: 4),
                        const Text('Let others get to know the real you.',
                            style: TextStyle(
                                fontSize: 14,
                                color: SocialPrototypeColors.textSecondary))
                      ],
                    ])),
                Expanded(child: body),
                const SizedBox(
                    height: 48,
                    width: double.infinity,
                    child: CustomPaint(painter: SocialSetupWavesPainter())),
              ]))));
  Widget _buildHeaderGraphic() {
    return Container(
      width: 58.0,
      height: 58.0,
      margin: const EdgeInsets.only(top: 8.0),
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          // Peach circle with people dots
          Container(
            width: 48.0,
            height: 48.0,
            decoration: const BoxDecoration(
              color: Color(0xFFF6DBC7),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Wrap(
                spacing: 4.0,
                runSpacing: 4.0,
                children: List.generate(
                  4,
                  (index) => Container(
                    width: 10.0,
                    height: 10.0,
                    decoration: const BoxDecoration(
                      color: SocialPrototypeColors.copperAccent,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),
          // Floating purple speech bubble
          Positioned(
            left: -8.0,
            bottom: 4.0,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 6.0, vertical: 4.0),
              decoration: BoxDecoration(
                color: SocialPrototypeColors.primaryPurple,
                borderRadius: BorderRadius.circular(10.0),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  3,
                  (index) => Container(
                    width: 3.0,
                    height: 3.0,
                    margin: const EdgeInsets.symmetric(horizontal: 1.0),
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SocialProfileSurface extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  const SocialProfileSurface(
      {super.key,
      required this.child,
      this.padding = const EdgeInsets.all(16),
      this.radius = 16});
  @override
  Widget build(BuildContext context) => Container(
      padding: padding,
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(color: SocialPrototypeColors.borderLight),
          boxShadow: [
            BoxShadow(
                color: Colors.black.withValues(alpha: .02),
                blurRadius: 8,
                offset: const Offset(0, 2))
          ]),
      child: child);
}

class SocialProfileControlTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final VoidCallback? onTap;
  const SocialProfileControlTile(
      {super.key, required this.title, required this.icon, this.onTap});
  @override
  Widget build(BuildContext context) => SocialProfileSurface(
      padding: EdgeInsets.zero,
      child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(16),
              child: Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
                  child: Row(children: [
                    Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                            color: const Color(0xFFF4ECFF),
                            borderRadius: BorderRadius.circular(10)),
                        child: Icon(icon,
                            size: 20,
                            color: SocialPrototypeColors.primaryPurple)),
                    const SizedBox(width: 14),
                    Expanded(
                        child: Text(title,
                            style: const TextStyle(
                                fontSize: 15.5,
                                fontWeight: FontWeight.w600,
                                color: SocialPrototypeColors.textPrimary))),
                    const Icon(Icons.arrow_forward_ios_rounded,
                        size: 15, color: Color(0xFF9E8E85))
                  ])))));
}

class SocialSetupWavesPainter extends CustomPainter {
  const SocialSetupWavesPainter();
  @override
  void paint(Canvas canvas, Size size) {
    // Copper upper boundary stroke / curve
    final copperPaint = Paint()
      ..color = SocialPrototypeColors.copperAccent
      ..style = PaintingStyle.fill;

    final copperPath = Path()
      ..moveTo(0, size.height * 0.20)
      ..cubicTo(
        size.width * 0.35,
        size.height * 0.65,
        size.width * 0.70,
        size.height * 0.75,
        size.width,
        size.height * 0.15,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(copperPath, copperPaint);

    // Deep purple base
    final purplePaint = Paint()
      ..color = SocialPrototypeColors.s01Purple
      ..style = PaintingStyle.fill;

    final purplePath = Path()
      ..moveTo(0, size.height * 0.40)
      ..cubicTo(
        size.width * 0.35,
        size.height * 0.85,
        size.width * 0.70,
        size.height * 0.90,
        size.width,
        size.height * 0.35,
      )
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();

    canvas.drawPath(purplePath, purplePaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Source selection cards with real toggle semantics and reduced-motion handling.
class SocialProfileChoice extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback? onTap;
  final bool expand;
  const SocialProfileChoice(
      {super.key,
      required this.label,
      required this.selected,
      this.onTap,
      this.expand = false});
  @override
  Widget build(BuildContext context) => Semantics(
      button: true,
      selected: selected,
      onTap: onTap,
      enabled: onTap != null,
      label: label,
      excludeSemantics: true,
      child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(12),
              child: AnimatedContainer(
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 150),
                  constraints: const BoxConstraints(minHeight: 48),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  decoration: BoxDecoration(
                      color: selected
                          ? SocialPrototypeColors.lavenderTint
                          : Colors.white,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: selected
                              ? SocialPrototypeColors.primaryPurple
                              : SocialPrototypeColors.borderLight,
                          width: selected ? 1.5 : 1.2),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withValues(alpha: .02),
                            blurRadius: 4,
                            offset: const Offset(0, 1))
                      ]),
                  child: Row(
                      mainAxisSize:
                          expand ? MainAxisSize.max : MainAxisSize.min,
                      mainAxisAlignment: expand
                          ? MainAxisAlignment.center
                          : MainAxisAlignment.start,
                      children: [
                        if (selected) ...[
                          Container(
                              width: 16,
                              height: 16,
                              decoration: const BoxDecoration(
                                  color: SocialPrototypeColors.primaryPurple,
                                  shape: BoxShape.circle),
                              child: const Icon(Icons.check_rounded,
                                  color: Colors.white, size: 11)),
                          const SizedBox(width: 6)
                        ],
                        Flexible(
                            child: Text(label,
                                style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: selected
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                    color: SocialPrototypeColors.s01Purple)))
                      ])))));
}

class SocialSetupPhotoRingPainter extends CustomPainter {
  final Color color;
  final double strokeWidth;
  final double dashWidth;
  final double dashSpace;

  SocialSetupPhotoRingPainter({
    required this.color,
    required this.strokeWidth,
    required this.dashWidth,
    required this.dashSpace,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke;

    final radius = size.width / 2;
    final center = Offset(size.width / 2, size.height / 2);
    final circumference = 2 * math.pi * radius;
    final dashCount = (circumference / (dashWidth + dashSpace)).floor();
    final sweepAngle = (2 * math.pi) / dashCount;
    final dashFraction = dashWidth / (dashWidth + dashSpace);

    for (int i = 0; i < dashCount; i++) {
      final startAngle = i * sweepAngle;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle,
        sweepAngle * dashFraction,
        false,
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
