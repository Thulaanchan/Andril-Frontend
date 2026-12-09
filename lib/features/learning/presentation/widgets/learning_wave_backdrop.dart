import 'package:flutter/material.dart';

import '../../../../app/themes/learning/learning_colors.dart';

/// Learning-only decorative backdrop. It does not affect hit testing or semantics.
class LearningWaveBackdrop extends StatelessWidget {
  const LearningWaveBackdrop({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Stack(children: [
        const Positioned(
          top: 0,
          left: 0,
          right: 0,
          height: 235,
          child: IgnorePointer(
            child: ExcludeSemantics(
              child: CustomPaint(painter: _LearningWavePainter()),
            ),
          ),
        ),
        child,
      ]);
}

class _LearningWavePainter extends CustomPainter {
  const _LearningWavePainter();

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final soft = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.82)
      ..cubicTo(
        size.width * 0.67,
        size.height * 0.55,
        size.width * 0.34,
        size.height * 1.12,
        0,
        size.height * 0.84,
      )
      ..close();
    canvas.drawPath(
      soft,
      Paint()..color = LearningColors.softWave.withValues(alpha: 0.65),
    );

    final accent = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, size.height * 0.22)
      ..cubicTo(
        size.width * 0.75,
        size.height * 0.32,
        size.width * 0.38,
        size.height * 0.13,
        0,
        size.height * 0.27,
      )
      ..close();
    canvas.drawPath(
      accent,
      Paint()..color = LearningColors.deepWave.withValues(alpha: 0.13),
    );
  }

  @override
  bool shouldRepaint(covariant _LearningWavePainter oldDelegate) => false;
}
