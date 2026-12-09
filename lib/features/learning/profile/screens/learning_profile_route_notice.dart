import 'package:flutter/material.dart';

import '../../../../app/themes/learning/learning_colors.dart';
import '../../presentation/widgets/learning_wave_backdrop.dart';

/// Safe profile-editor state while ownership or profile data cannot be verified.
class LearningProfileRouteNotice extends StatelessWidget {
  const LearningProfileRouteNotice({super.key, required this.onReturn});

  final VoidCallback onReturn;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: LearningColors.background,
      appBar: AppBar(
        backgroundColor: LearningColors.background,
        title: const Text('Learning profile'),
        leading: IconButton(
          tooltip: 'Return to Learning',
          icon: const Icon(Icons.arrow_back_rounded),
          onPressed: onReturn,
        ),
      ),
      body: LearningWaveBackdrop(
        child: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(24),
                  boxShadow: [
                    BoxShadow(
                      color: LearningColors.primary.withValues(alpha: .07),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.person_off_outlined,
                        size: 44, color: LearningColors.primary),
                    const SizedBox(height: 16),
                    const Text('Profile unavailable',
                        style: TextStyle(
                            color: LearningColors.heading,
                            fontSize: 20,
                            fontWeight: FontWeight.w800)),
                    const SizedBox(height: 8),
                    const Text(
                      'Your Learning profile could not be verified right now. Please return and try again later.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                          color: LearningColors.secondaryText, height: 1.4),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: onReturn,
                        style: FilledButton.styleFrom(
                          backgroundColor: LearningColors.primary,
                          foregroundColor: Colors.white,
                          minimumSize: const Size(48, 48),
                        ),
                        child: const Text('Return to Learning'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
