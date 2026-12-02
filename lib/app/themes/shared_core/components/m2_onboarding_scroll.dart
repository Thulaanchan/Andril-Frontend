import 'package:flutter/material.dart';

/// Keeps onboarding pages still at normal sizes while preserving access to
/// every control on short screens, with the keyboard open, or at larger text.
ScrollPhysics m2OnboardingScrollPhysics(BuildContext context) {
  final availableHeight = MediaQuery.sizeOf(context).height -
      MediaQuery.viewInsetsOf(context).bottom;
  final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
  if (availableHeight < 760 || textScale > 1.15) {
    return const BouncingScrollPhysics();
  }
  return const NeverScrollableScrollPhysics();
}
