import 'package:flutter/material.dart';
import '../../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../../app/themes/shared_core/spacing/m2_spacing.dart';

/// The three module illustrations shown together on the welcome screen.
class ModuleShowcaseWidget extends StatelessWidget {
  const ModuleShowcaseWidget({super.key, this.sizeFactor = 1});

  final double sizeFactor;

  static const _basePath =
      'assets/images/shared_core/onboarding/10 Choose_Modules_No_Logo_1440x3120/';

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 320 * sizeFactor,
        height: 274 * sizeFactor,
        child: Transform.scale(
          scale: sizeFactor,
          child: const SizedBox(
            width: 320,
            height: 274,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                const Positioned(
                  top: 0,
                  left: 90,
                  child: _ModuleCircle(
                    size: 140,
                    imagePath: '${_basePath}learning.png',
                    color: M2Colors.moduleLearning,
                    label: 'Learning',
                    icon: Icons.menu_book_rounded,
                    badgeAlignment: Alignment(1.1, 0.64),
                  ),
                ),
                const Positioned(
                  left: 2,
                  bottom: 0,
                  child: _ModuleCircle(
                    size: 132,
                    imagePath: '${_basePath}hobbies.png',
                    color: M2Colors.moduleHobbies,
                    label: 'Hobbies',
                    icon: Icons.palette_rounded,
                    badgeAlignment: Alignment(0.78, 0.92),
                  ),
                ),
                const Positioned(
                  right: 2,
                  bottom: 0,
                  child: _ModuleCircle(
                    size: 132,
                    imagePath: '${_basePath}social.png',
                    color: M2Colors.moduleSocial,
                    label: 'Social',
                    icon: Icons.people_alt_rounded,
                    badgeAlignment: Alignment(0.7, 0.92),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ModuleCircle extends StatelessWidget {
  const _ModuleCircle({
    required this.size,
    required this.imagePath,
    required this.color,
    required this.label,
    required this.icon,
    required this.badgeAlignment,
  });

  final double size;
  final String imagePath;
  final Color color;
  final String label;
  final IconData icon;
  final Alignment badgeAlignment;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              border:
                  Border.all(color: color.withValues(alpha: 0.72), width: 3),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: 0.24),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: ClipOval(
              child: Image.asset(
                imagePath,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => ColoredBox(
                  color: color.withValues(alpha: 0.14),
                  child: Icon(icon, color: color, size: size * 0.42),
                ),
              ),
            ),
          ),
          Align(
            alignment: badgeAlignment,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(M2Spacing.radiusPill),
                border: Border.all(color: Colors.white, width: 2),
                boxShadow: [
                  BoxShadow(
                    color: color.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, size: 14, color: Colors.white),
                  const SizedBox(width: 4),
                  Text(
                    label,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
