import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../app/themes/shared_core/components/m2_buttons.dart';
import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';
import '../../../core/security/session/session_controller.dart';
import '../../language_selection/domain/models/app_language.dart';
import '../localization/settings_localizations.dart';
import '../viewmodels/settings_access_controller.dart';
import '../widgets/settings_components.dart';
import '../widgets/settings_info_banner.dart';
import '../widgets/settings_top_banner.dart';

/// Screen SET-05 — Premium Membership.
///
/// Implements subscription plan selection, premium benefit highlights,
/// current tier presentation, and controlled mock interaction behavior.
class PremiumMembershipScreen extends StatefulWidget {
  const PremiumMembershipScreen({
    super.key,
    required this.session,
    this.language,
  });

  final SessionController? session;
  final AppLanguage? language;

  @override
  State<PremiumMembershipScreen> createState() =>
      _PremiumMembershipScreenState();
}

class _PremiumMembershipScreenState extends State<PremiumMembershipScreen> {
  SettingsAccessController? _access;
  int _selectedPlanIndex = 2; // Default to 12 Months (Best Value)
  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    final session = widget.session;
    if (session != null) {
      _access = SettingsAccessController(session)..addListener(_changed);
    }
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _access?.removeListener(_changed);
    _access?.dispose();
    super.dispose();
  }

  void _handleSubscribe(SettingsLocalizations strings) {
    if (_isLoading) return;
    setState(() => _isLoading = true);

    Future.delayed(const Duration(milliseconds: 300), () {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(strings.paymentProcessingDeferred),
            behavior: SnackBarBehavior.floating,
          ),
        );
    });
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.language == null
        ? SettingsLocalizations.of(context)
        : SettingsLocalizations(widget.language!);

    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? Theme.of(context).colorScheme.surface
          : SettingsStyle.background,
      appBar: SettingsHeader(
        title: strings.premiumTitle,
        backLabel: strings.back,
      ),
      body: SafeArea(
        top: false,
        child: !(_access?.hasAccountAccess ?? false)
            ? Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Text(
                    strings.accessDenied,
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            : Align(
                alignment: Alignment.topCenter,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 600),
                  child: SingleChildScrollView(
                    key: const ValueKey('premium-membership-scroll'),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Screen Banner with Crown / Star Icon
                        SettingsTopBanner(
                          icon: Icons.workspace_premium_rounded,
                          title: strings.upgradeToPremium,
                          subtitle: strings.premiumSubtitle,
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // Current Membership Card
                        Material(
                          color: SettingsStyle.surface(context),
                          borderRadius: SettingsStyle.radius,
                          clipBehavior: Clip.antiAlias,
                          elevation: isDark ? 0 : 1,
                          shadowColor: Colors.black.withValues(alpha: 0.04),
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Row(
                              children: [
                                Container(
                                  width: 44,
                                  height: 44,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFFEF3C7),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.star_rounded,
                                    color: Color(0xFFD97706),
                                    size: 24,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        strings.currentPlan,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w500,
                                          color: isDark
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        strings.freePlan,
                                        style: TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                          color: SettingsStyle.text(context),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF1F5F9),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: const Text(
                                    'STANDARD',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF64748B),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: M2Spacing.lg),

                        // Plans Header
                        Text(
                          strings.chooseYourPlan,
                          style: M2Typography.cardTitle.copyWith(
                            fontSize: 16.5,
                            fontWeight: FontWeight.bold,
                            color: SettingsStyle.text(context),
                          ),
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // Plan 1: 1 Month
                        _PlanCard(
                          key: const ValueKey('plan-card-1month'),
                          title: strings.plan1Month,
                          price: 'LKR 1,500',
                          period: '/ month',
                          isSelected: _selectedPlanIndex == 0,
                          onTap: () => setState(() => _selectedPlanIndex = 0),
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // Plan 2: 3 Months
                        _PlanCard(
                          key: const ValueKey('plan-card-3months'),
                          title: strings.plan3Months,
                          price: 'LKR 3,900',
                          period: '/ 3 months',
                          badge: strings.save15Percent,
                          badgeColor: const Color(0xFF10B981),
                          isSelected: _selectedPlanIndex == 1,
                          onTap: () => setState(() => _selectedPlanIndex = 1),
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // Plan 3: 12 Months (Best Value)
                        _PlanCard(
                          key: const ValueKey('plan-card-12months'),
                          title: strings.plan12Months,
                          price: 'LKR 12,000',
                          period: '/ year',
                          badge: strings.bestValue,
                          badgeColor: const Color(0xFFF59E0B),
                          subBadge: strings.save33Percent,
                          isSelected: _selectedPlanIndex == 2,
                          onTap: () => setState(() => _selectedPlanIndex = 2),
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        // Benefits Section
                        Material(
                          color: SettingsStyle.surface(context),
                          borderRadius: SettingsStyle.radius,
                          clipBehavior: Clip.antiAlias,
                          elevation: isDark ? 0 : 1,
                          shadowColor: Colors.black.withValues(alpha: 0.04),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            child: Column(
                              children: [
                                _BenefitRow(text: strings.premiumBenefit1),
                                const Divider(height: 20, thickness: 0.8),
                                _BenefitRow(text: strings.premiumBenefit2),
                                const Divider(height: 20, thickness: 0.8),
                                _BenefitRow(text: strings.premiumBenefit3),
                                const Divider(height: 20, thickness: 0.8),
                                _BenefitRow(text: strings.premiumBenefit4),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        // Action Button
                        M2PrimaryButton(
                          key: const ValueKey('subscribe-button'),
                          text: strings.subscribeNow,
                          isLoading: _isLoading,
                          onPressed: () => _handleSubscribe(strings),
                        ),
                        const SizedBox(height: M2Spacing.md),

                        // Disclaimer / Terms
                        SettingsInfoBanner(
                          icon: Icons.info_outline,
                          message: strings.premiumTermsNotice,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
      ),
    );
  }
}

class _PlanCard extends StatelessWidget {
  const _PlanCard({
    super.key,
    required this.title,
    required this.price,
    required this.period,
    this.badge,
    this.badgeColor,
    this.subBadge,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String price;
  final String period;
  final String? badge;
  final Color? badgeColor;
  final String? subBadge;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isSelected
        ? M2Colors.primaryTeal
        : (isDark ? const Color(0xFF334155) : const Color(0xFFE2E8F0));

    return InkWell(
      onTap: onTap,
      borderRadius: SettingsStyle.radius,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: SettingsStyle.surface(context),
          borderRadius: SettingsStyle.radius,
          border: Border.all(
            color: borderColor,
            width: isSelected ? 2 : 1,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: M2Colors.primaryTeal.withValues(alpha: 0.12),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          children: [
            // Selection indicator
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? M2Colors.primaryTeal
                      : const Color(0xFF94A3B8),
                  width: isSelected ? 6 : 1.5,
                ),
              ),
            ),
            const SizedBox(width: 14),

            // Title & subBadge
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: SettingsStyle.text(context),
                        ),
                      ),
                      if (badge != null)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(
                            color: (badgeColor ?? M2Colors.primaryTeal)
                                .withValues(alpha: 0.15),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: Text(
                            badge!,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: badgeColor ?? M2Colors.primaryTeal,
                            ),
                          ),
                        ),
                    ],
                  ),
                  if (subBadge != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      subBadge!,
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF10B981),
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ],
              ),
            ),

            // Price & Period
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: SettingsStyle.text(context),
                  ),
                ),
                Text(
                  period,
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark
                        ? Theme.of(context).colorScheme.onSurfaceVariant
                        : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _BenefitRow extends StatelessWidget {
  const _BenefitRow({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          decoration: const BoxDecoration(
            color: Color(0xFFDCFCE7),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.check_rounded,
            size: 14,
            color: Color(0xFF16A34A),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.35,
              fontWeight: FontWeight.w500,
              color: isDark
                  ? Theme.of(context).colorScheme.onSurface
                  : const Color(0xFF1E293B),
            ),
          ),
        ),
      ],
    );
  }
}
