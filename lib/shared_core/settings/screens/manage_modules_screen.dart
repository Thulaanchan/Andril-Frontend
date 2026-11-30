import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';
import '../../../core/security/session/session_controller.dart';
import '../../language_selection/domain/models/app_language.dart';
import '../localization/settings_localizations.dart';
import '../viewmodels/settings_access_controller.dart';
import '../widgets/settings_components.dart';
import '../widgets/settings_info_banner.dart';
import '../widgets/settings_module_card.dart';
import '../widgets/settings_top_banner.dart';

/// Screen SET-01 — Manage Modules: Learning, Hobbies & Social.
///
/// Complies with SET-B.1 rules:
/// - Authoritative display of the three ANDRIL modules.
/// - Prevents unauthorized lifecycle activation or bypass to Module Home.
/// - Explains the 21-day reactivation and permanent deletion rules.
class ManageModulesScreen extends StatefulWidget {
  const ManageModulesScreen({
    super.key,
    required this.session,
    this.language,
  });

  final SessionController? session;
  final AppLanguage? language;

  @override
  State<ManageModulesScreen> createState() => _ManageModulesScreenState();
}

class _ManageModulesScreenState extends State<ManageModulesScreen> {
  SettingsAccessController? _access;

  // Local presentation state; authoritative lifecycle updates are deferred to SET-B.2.
  bool _learningActive = true;
  bool _hobbiesActive = false;
  bool _socialActive = false;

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

  void _showAdvisory(String message) {
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  void _handleModuleToggle(String moduleId, bool currentVal, SettingsLocalizations strings) {
    // Rule 10.4 & 10.5: Module activation, reactivation, and deactivation require
    // verified backend contracts and strict eligibility enforcement.
    // In SET-B.1, we prevent false activation/deactivation and explain truthful status.
    _showAdvisory(strings.moduleLifecycleUnavailable);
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
        title: strings.manageModulesTitle,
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
                    key: const ValueKey('manage-modules-scroll'),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Screen Banner with Layers Icon
                        SettingsTopBanner(
                          icon: Icons.layers_outlined,
                          title: strings.manageModulesTitle,
                          subtitle: strings.manageModulesSubtitle,
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // Learning Module Card
                        SettingsModuleCard(
                          key: const ValueKey('module-card-learning'),
                          title: strings.learningTitle,
                          description: strings.learningDescription,
                          icon: Icons.school_outlined,
                          iconColor: M2Colors.moduleLearning,
                          iconBgColor: const Color(0xFFE0F2FE),
                          statusLabel: strings.active,
                          statusTextColor: const Color(0xFF16A34A),
                          statusBgColor: const Color(0xFFDCFCE7),
                          isActive: _learningActive,
                          onToggle: (val) =>
                              _handleModuleToggle('learning', _learningActive, strings),
                          onTap: () =>
                              _handleModuleToggle('learning', _learningActive, strings),
                        ),
                        const SizedBox(height: M2Spacing.md),

                        // Hobbies Module Card
                        SettingsModuleCard(
                          key: const ValueKey('module-card-hobbies'),
                          title: strings.hobbiesTitle,
                          description: strings.hobbiesDescription,
                          icon: Icons.palette_outlined,
                          iconColor: M2Colors.moduleHobbies,
                          iconBgColor: const Color(0xFFD1FAE5),
                          statusLabel: strings.notActivated,
                          statusTextColor: const Color(0xFF64748B),
                          statusBgColor: const Color(0xFFF1F5F9),
                          isActive: _hobbiesActive,
                          onToggle: (val) =>
                              _handleModuleToggle('hobbies', _hobbiesActive, strings),
                          onTap: () =>
                              _handleModuleToggle('hobbies', _hobbiesActive, strings),
                        ),
                        const SizedBox(height: M2Spacing.md),

                        // Social Module Card
                        SettingsModuleCard(
                          key: const ValueKey('module-card-social'),
                          title: strings.socialTitle,
                          description: strings.socialDescription,
                          icon: Icons.groups_outlined,
                          iconColor: const Color(0xFFE11D48),
                          iconBgColor: const Color(0xFFFEE2E2),
                          statusLabel: strings.notActivated,
                          statusTextColor: const Color(0xFFE11D48),
                          statusBgColor: const Color(0xFFFFE4E6),
                          isActive: _socialActive,
                          onToggle: (val) =>
                              _handleModuleToggle('social', _socialActive, strings),
                          onTap: () =>
                              _handleModuleToggle('social', _socialActive, strings),
                        ),
                        const SizedBox(height: M2Spacing.lg),

                        // Privacy & Isolation Notice Banner
                        SettingsInfoBanner(
                          icon: Icons.info_outline,
                          message: strings.modulePrivacyNotice,
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        // Module Rules Section
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 10),
                          child: Text(
                            strings.moduleRules,
                            style: M2Typography.cardTitle.copyWith(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: SettingsStyle.text(context),
                            ),
                          ),
                        ),
                        Material(
                          color: SettingsStyle.surface(context),
                          borderRadius: SettingsStyle.radius,
                          clipBehavior: Clip.antiAlias,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 12),
                            child: Column(
                              children: [
                                _RuleRow(
                                  icon: Icons.calendar_today_outlined,
                                  title: strings.reactivationPeriod,
                                  description: strings.reactivationPeriodDesc,
                                ),
                                const Divider(height: 24, thickness: 0.8),
                                _RuleRow(
                                  icon: Icons.delete_outline,
                                  title: strings.after21Days,
                                  description: strings.after21DaysDesc,
                                ),
                                const Divider(height: 24, thickness: 0.8),
                                _RuleRow(
                                  icon: Icons.lock_outline,
                                  title: strings.independentAndPrivate,
                                  description: strings.independentAndPrivateDesc,
                                ),
                              ],
                            ),
                          ),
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

class _RuleRow extends StatelessWidget {
  const _RuleRow({
    required this.icon,
    required this.title,
    required this.description,
  });

  final IconData icon;
  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: isDark
                ? Theme.of(context).colorScheme.surfaceContainerHighest
                : const Color(0xFFE6F7F5),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(icon, size: 19, color: M2Colors.primaryTeal),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 2),
              Text(
                description,
                style: TextStyle(
                  fontSize: 12.5,
                  height: 1.35,
                  color: isDark
                      ? Theme.of(context).colorScheme.onSurfaceVariant
                      : const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
