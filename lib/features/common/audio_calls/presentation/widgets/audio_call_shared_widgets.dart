import 'package:flutter/material.dart';

import '../../../chat/domain/module_config.dart';

class AudioCallPalette {
  const AudioCallPalette(this.accent, this.background, this.ink);

  final Color accent;
  final Color background;
  final Color ink;

  static AudioCallPalette forModule(AndrilModuleType module) =>
      switch (module) {
        AndrilModuleType.learning => const AudioCallPalette(
            Color(0xFF2563EB), Color(0xFFEEF2FF), Color(0xFF162B56)),
        AndrilModuleType.hobbies => const AudioCallPalette(
            Color(0xFF16A34A), Color(0xFFECFDF5), Color(0xFF123E2C)),
        AndrilModuleType.social => const AudioCallPalette(
            Color(0xFF330099), Color(0xFFFAF7F2), Color(0xFF2B1551)),
      };
}

String audioCallModuleName(AndrilModuleType module) => switch (module) {
      AndrilModuleType.learning => 'Learning',
      AndrilModuleType.hobbies => 'Hobbies',
      AndrilModuleType.social => 'Dating',
    };

double audioCallAvatarSize(double width) =>
    (width * .33 * 1.308).clamp(76, 132).toDouble();

double audioCallNameSize(double width) =>
    (width * .08 * 1.308).clamp(26, 36).toDouble();

class AudioCallBackButton extends StatelessWidget {
  const AudioCallBackButton({required this.color, required this.onPressed});

  final Color color;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Back to chat',
        child: SizedBox(
          width: 43,
          height: 43,
          child: OutlinedButton(
            key: const Key('audio-call-back'),
            onPressed: onPressed,
            style: OutlinedButton.styleFrom(
              shape: const CircleBorder(),
              side: BorderSide(color: color),
              padding: EdgeInsets.zero,
              foregroundColor: color,
            ),
            child: const Icon(Icons.arrow_back_ios_new, size: 21),
          ),
        ),
      );
}

class AudioCallVoicePill extends StatelessWidget {
  const AudioCallVoicePill(
      {required this.accent,
      required this.background,
      this.label = 'VOICE CALL'});

  final Color accent;
  final Color background;
  final String label;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: Color.lerp(background, Colors.white, .88),
          border: Border.all(color: accent.withValues(alpha: .35)),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: accent,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: .24,
          ),
        ),
      );
}

class AudioCallRecipientAvatar extends StatelessWidget {
  const AudioCallRecipientAvatar({
    required this.asset,
    required this.size,
    required this.accent,
    required this.pulse,
    this.semanticLabel = 'Recipient profile photo',
  });

  final String asset;
  final double size;
  final Color accent;
  final Animation<double> pulse;
  final String semanticLabel;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        key: const Key('audio-call-pulse'),
        animation: pulse,
        builder: (context, child) {
          final t = Curves.easeInOut.transform(pulse.value);
          final innerSpread = 13 + (18 - 13) * t;
          final outerSpread = 31 + (36 - 31) * t;
          return Container(
            width: size,
            height: size,
            margin: const EdgeInsets.fromLTRB(0, 23, 0, 22),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: [
                BoxShadow(
                  color: accent.withValues(alpha: .12 - (.01 * t)),
                  blurRadius: 0,
                  spreadRadius: innerSpread,
                ),
                BoxShadow(
                  color: accent.withValues(alpha: .05 - (.01 * t)),
                  blurRadius: 0,
                  spreadRadius: outerSpread,
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: child,
          );
        },
        child: Image.asset(
          asset,
          fit: BoxFit.cover,
          semanticLabel: semanticLabel,
          errorBuilder: (context, error, stackTrace) => const ColoredBox(
            color: Color(0xFFE7EAF1),
            child: Center(child: Icon(Icons.person_outline, size: 52)),
          ),
        ),
      );
}

class AudioCallIconButton extends StatelessWidget {
  const AudioCallIconButton({
    super.key,
    required this.icon,
    required this.label,
    required this.onPressed,
    required this.foreground,
    required this.size,
    required this.background,
    this.border,
    this.shadow,
  });

  final IconData icon;
  final String label;
  final VoidCallback? onPressed;
  final Color foreground;
  final double size;
  final Color background;
  final Color? border;
  final Color? shadow;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        enabled: onPressed != null,
        label: label,
        child: SizedBox(
          width: size,
          height: size,
          child: IconButton(
            onPressed: onPressed,
            tooltip: label,
            style: IconButton.styleFrom(
              backgroundColor: background,
              foregroundColor: foreground,
              side:
                  border == null ? BorderSide.none : BorderSide(color: border!),
              shadowColor: shadow ?? Colors.transparent,
              elevation: shadow == null ? 0 : 4,
              shape: const CircleBorder(),
              padding: EdgeInsets.zero,
            ),
            icon: Icon(icon, size: 26),
          ),
        ),
      );
}
