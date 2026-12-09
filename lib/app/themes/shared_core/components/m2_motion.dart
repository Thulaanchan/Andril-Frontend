import 'package:flutter/material.dart';

/// Shared timing for small onboarding transitions and selection feedback.
abstract final class M2Motion {
  static const fast = Duration(milliseconds: 120);
  static const standard = Duration(milliseconds: 200);
  static const transition = Duration(milliseconds: 240);
  static const slow = Duration(milliseconds: 300);
  static const splashReveal = Duration(milliseconds: 450);

  static Duration accessible(BuildContext context, Duration duration) =>
      MediaQuery.disableAnimationsOf(context) ? Duration.zero : duration;
}
