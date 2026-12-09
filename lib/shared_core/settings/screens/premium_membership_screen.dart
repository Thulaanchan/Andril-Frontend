import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../app/themes/shared_core/components/m2_buttons.dart';
import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';
import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';
import '../../language_selection/domain/models/app_language.dart';
import '../localization/settings_localizations.dart';
import '../viewmodels/settings_access_controller.dart';
import '../widgets/settings_components.dart';
import '../widgets/settings_info_banner.dart';
import '../widgets/settings_top_banner.dart';

/// Screen SET-05 — Premium Membership.
///
/// Presents premium information without claiming unverified prices or access.
class PremiumMembershipScreen extends StatefulWidget {
  const PremiumMembershipScreen({
    super.key,
    required this.session,
    this.apiClient,
    this.language,
  });

  final SessionController? session;
  final AndrilApiClient? apiClient;
  final AppLanguage? language;

  @override
  State<PremiumMembershipScreen> createState() =>
      _PremiumMembershipScreenState();
}

class _PremiumMembershipScreenState extends State<PremiumMembershipScreen> {
  SettingsAccessController? _access;
  String? _coverageLabel;
  String? _coverageBadge;

  @override
  void initState() {
    super.initState();
    final session = widget.session;
    if (session != null) {
      _access = SettingsAccessController(session)..addListener(_changed);
      _loadPremiumCoverage();
    }
  }

  Future<void> _loadPremiumCoverage() async {
    final api = widget.apiClient;
    final backendSession = widget.session?.backendSession;
    if (api == null || backendSession == null) return;
    try {
      final coverages = await api.getEconomyPremiumCoverage(backendSession);
      if (!mounted || widget.session?.backendSession != backendSession) return;
      final active = coverages
          .where((c) => c['revoked'] != true && c['coverage'] is String)
          .toList(growable: false);
      setState(() {
        if (active.isNotEmpty) {
          _coverageLabel = active.first['coverage'] as String;
          _coverageBadge = 'ACTIVE';
        } else {
          _coverageLabel = 'No active membership';
          _coverageBadge = 'NONE';
        }
      });
    } catch (_) {
      // Fail closed: retain unverified state when premium read is unavailable.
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
                          title: strings.premiumTitle,
                          subtitle:
                              'Verified plans and entitlements are not connected.',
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
                                        _coverageLabel ??
                                            'Membership status unavailable',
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
                                  child: Text(
                                    _coverageBadge ?? 'UNVERIFIED',
                                    style: const TextStyle(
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
                          'Plan catalogue unavailable',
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
                          price: 'Price unavailable',
                          period: '/ month',
                          isSelected: false,
                          onTap: null,
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // Plan 2: 3 Months
                        _PlanCard(
                          key: const ValueKey('plan-card-3months'),
                          title: strings.plan3Months,
                          price: 'Price unavailable',
                          period: '/ 3 months',
                          isSelected: false,
                          onTap: null,
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // Plan 3: 12 Months (Best Value)
                        _PlanCard(
                          key: const ValueKey('plan-card-12months'),
                          title: strings.plan12Months,
                          price: 'Price unavailable',
                          period: '/ year',
                          isSelected: false,
                          onTap: null,
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        const SettingsInfoBanner(
                          icon: Icons.info_outline,
                          message:
                              'Premium benefits are unavailable until verified by the membership service.',
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        // Action Button
                        const M2PrimaryButton(
                          key: const ValueKey('subscribe-button'),
                          text: 'Subscriptions unavailable',
                          onPressed: null,
                        ),
                        const SizedBox(height: M2Spacing.md),

                        // Disclaimer / Terms
                        const SettingsInfoBanner(
                          icon: Icons.info_outline,
                          message:
                              'Verified membership, prices and checkout are not connected for this account.',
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
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String price;
  final String period;
  final bool isSelected;
  final VoidCallback? onTap;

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
                    ],
                  ),
                ],
              ),
            ),

            // Price & Period
            Flexible(
                child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  price,
                  textAlign: TextAlign.end,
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
            )),
          ],
        ),
      ),
    );
  }
}
