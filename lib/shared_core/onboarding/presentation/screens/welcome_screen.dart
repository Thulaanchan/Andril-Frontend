import 'package:flutter/material.dart';
import '../../../../app/themes/shared_core/components/m2_background_scaffold.dart';
import '../../../../app/themes/shared_core/components/m2_buttons.dart';
import '../../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../../app/themes/shared_core/typography/m2_typography.dart';
import '../localization/onboarding_localizations.dart';
import '../viewmodels/welcome_viewmodel.dart';
import '../widgets/brand_logo_header.dart';
import '../widgets/module_showcase_widget.dart';
import '../widgets/value_proposition_bar.dart';

/// Screen 03: Welcome to Andril Screen.
///
/// Implements the finalized `03 Andril Welcome_screen.png` design:
/// - Brand logo and tagline at top.
/// - "Welcome to Andril" hero heading and three-module value proposition text.
/// - Overlapping circular module showcase (Learning, Hobbies, Social).
/// - Three-pillar value bar ("Real people", "Safe & private", "Multiple ways").
/// - "Create Account" primary action button with forward arrow.
/// - "Log In" secondary outlined action button.
class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({
    super.key,
    this.onCreateAccount,
    this.onLogIn,
    this.viewModel,
  });

  final VoidCallback? onCreateAccount;
  final VoidCallback? onLogIn;
  final WelcomeViewModel? viewModel;

  @override
  Widget build(BuildContext context) {
    final effectiveViewModel = viewModel ??
        WelcomeViewModel(
          onNavigateToRegister: onCreateAccount,
          onNavigateToLogin: onLogIn,
        );
    final l10n = OnboardingLocalizations.of(context);

    return M2BackgroundScaffold(
      body: LayoutBuilder(
        builder: (context, constraints) {
          final textScale = MediaQuery.textScalerOf(context).scale(14) / 14;
          final compact = constraints.maxHeight < 760 || textScale > 1.1;
          final emergencyScroll =
              constraints.maxHeight < 680 || textScale > 1.25;
          final horizontalPadding =
              constraints.maxWidth < 360 ? 16.0 : M2Spacing.xl;
          final content = Padding(
            padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                Center(
                  child: BrandLogoHeader(
                    emblemSize: compact ? 48 : 56,
                    spacing: 4,
                  ),
                ),
                Text(
                  l10n.welcomeHeading,
                  style: M2Typography.welcomeHeadline.copyWith(
                    fontSize:
                        compact ? 27 : M2Typography.welcomeHeadline.fontSize,
                  ),
                  textAlign: TextAlign.center,
                ),
                Text(
                  l10n.welcomeDescription,
                  style: M2Typography.welcomeDescription.copyWith(
                    fontSize:
                        compact ? 14 : M2Typography.welcomeDescription.fontSize,
                  ),
                  textAlign: TextAlign.center,
                ),
                ModuleShowcaseWidget(sizeFactor: compact ? 0.78 : 0.9),
                const ValuePropositionBar(),
                M2PrimaryButton(
                  text: l10n.createAccountButton,
                  onPressed: effectiveViewModel.createAccount,
                ),
                M2SecondaryButton(
                  text: l10n.logInButton,
                  onPressed: effectiveViewModel.logIn,
                ),
              ],
            ),
          );

          if (emergencyScroll) {
            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: M2Spacing.sm),
              child: content,
            );
          }

          return SingleChildScrollView(
            physics: const NeverScrollableScrollPhysics(),
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: content,
            ),
          );
        },
      ),
    );
  }
}
