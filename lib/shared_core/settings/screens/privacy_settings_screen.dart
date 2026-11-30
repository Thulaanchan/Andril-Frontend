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
import '../widgets/settings_top_banner.dart';

/// Screen SET-04 — Privacy & Personal Data.
///
/// Implements Account Privacy overview, Private Module Settings navigation/advisory,
/// Account Safety & Data controls, and reinforces strict module boundary isolation.
class PrivacySettingsScreen extends StatefulWidget {
  const PrivacySettingsScreen({
    super.key,
    required this.session,
    this.language,
  });

  final SessionController? session;
  final AppLanguage? language;

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  SettingsAccessController? _access;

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
        title: strings.privacyTitle,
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
                    key: const ValueKey('privacy-settings-scroll'),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Screen Banner with Shield Icon
                        SettingsTopBanner(
                          icon: Icons.shield_outlined,
                          subtitle: strings.privacySubtitle,
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // Account Privacy Card
                        _PrivacyNavCard(
                          key: const ValueKey('card-account-privacy'),
                          icon: Icons.lock_outline,
                          title: strings.accountPrivacy,
                          subtitle: strings.accountPrivacyDesc,
                          onTap: () =>
                              _showAdvisory(strings.accountPrivacyDesc),
                        ),
                        const SizedBox(height: M2Spacing.lg),

                        // Private Module Settings Section
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            strings.privateModuleSettings,
                            style: M2Typography.infoText.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant
                                  : SettingsStyle.muted,
                            ),
                          ),
                        ),
                        Material(
                          color: SettingsStyle.surface(context),
                          borderRadius: SettingsStyle.radius,
                          clipBehavior: Clip.antiAlias,
                          elevation: isDark ? 0 : 1,
                          shadowColor: Colors.black.withValues(alpha: 0.04),
                          child: Column(
                            children: [
                              _PrivacyTile(
                                key: const ValueKey('tile-learning-privacy'),
                                icon: Icons.menu_book_outlined,
                                title: strings.learningPrivacy,
                                subtitle: strings.learningPrivacyDesc,
                                onTap: () =>
                                    _showAdvisory(strings.learningPrivacyDesc),
                              ),
                              const Divider(height: 1, thickness: 0.8),
                              _PrivacyTile(
                                key: const ValueKey('tile-hobbies-privacy'),
                                icon: Icons.explore_outlined,
                                title: strings.hobbiesPrivacy,
                                subtitle: strings.hobbiesPrivacyDesc,
                                onTap: () =>
                                    _showAdvisory(strings.hobbiesPrivacyDesc),
                              ),
                              const Divider(height: 1, thickness: 0.8),
                              _PrivacyTile(
                                key: const ValueKey('tile-social-privacy'),
                                icon: Icons.groups_outlined,
                                title: strings.socialPrivacy,
                                subtitle: strings.socialPrivacyDesc,
                                onTap: () =>
                                    _showAdvisory(strings.socialPrivacyDesc),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: M2Spacing.lg),

                        // Account Safety & Data Section
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            strings.accountSafetyAndData,
                            style: M2Typography.infoText.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Theme.of(context)
                                      .colorScheme
                                      .onSurfaceVariant
                                  : SettingsStyle.muted,
                            ),
                          ),
                        ),
                        Material(
                          color: SettingsStyle.surface(context),
                          borderRadius: SettingsStyle.radius,
                          clipBehavior: Clip.antiAlias,
                          elevation: isDark ? 0 : 1,
                          shadowColor: Colors.black.withValues(alpha: 0.04),
                          child: Column(
                            children: [
                              _PrivacyTile(
                                key: const ValueKey('tile-blocked-accounts'),
                                icon: Icons.shield_outlined,
                                title: strings.blockedAccounts,
                                subtitle: strings.blockedAccountsDesc,
                                onTap: () =>
                                    _showAdvisory(strings.blockedAccountsDesc),
                              ),
                              const Divider(height: 1, thickness: 0.8),
                              _PrivacyTile(
                                key: const ValueKey('tile-personal-data-info'),
                                icon: Icons.info_outline,
                                title: strings.personalDataInfo,
                                subtitle: strings.personalDataInfoDesc,
                                onTap: () =>
                                    _showAdvisory(strings.personalDataInfoDesc),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        // Bottom Privacy & Module Separation Notice
                        SettingsInfoBanner(
                          icon: Icons.lock_outline,
                          message: strings.identitiesSeparateNotice,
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

class _PrivacyNavCard extends StatelessWidget {
  const _PrivacyNavCard({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final cardBg = SettingsStyle.surface(context);
    final textCol = SettingsStyle.text(context);

    return Material(
      color: cardBg,
      borderRadius: SettingsStyle.radius,
      clipBehavior: Clip.antiAlias,
      elevation: isDark ? 0 : 1,
      shadowColor: Colors.black.withValues(alpha: 0.04),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: isDark
                      ? Theme.of(context).colorScheme.surfaceContainerHighest
                      : const Color(0xFFE6F7F5),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 22, color: M2Colors.primaryTeal),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: M2Typography.cardTitle.copyWith(
                        fontSize: 16.5,
                        fontWeight: FontWeight.bold,
                        color: textCol,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: isDark
                            ? Theme.of(context).colorScheme.onSurfaceVariant
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_rounded,
                size: 20,
                color: isDark
                    ? Theme.of(context).colorScheme.primary
                    : M2Colors.primaryTeal,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PrivacyTile extends StatelessWidget {
  const _PrivacyTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final textCol = SettingsStyle.text(context);

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: isDark
                    ? Theme.of(context).colorScheme.surfaceContainerHighest
                    : const Color(0xFFE6F7F5),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, size: 21, color: M2Colors.primaryTeal),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w600,
                      color: textCol,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12.5,
                      color: isDark
                          ? Theme.of(context).colorScheme.onSurfaceVariant
                          : const Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              Icons.chevron_right,
              size: 22,
              color: isDark
                  ? Theme.of(context).colorScheme.onSurfaceVariant
                  : const Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}
