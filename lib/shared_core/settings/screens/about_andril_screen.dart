import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';
import '../../../core/security/session/session_controller.dart';
import '../../language_selection/domain/models/app_language.dart';
import '../localization/settings_localizations.dart';
import '../viewmodels/settings_access_controller.dart';
import '../widgets/settings_components.dart';

/// Screen SET-11 — About ANDRIL.
///
/// Implements platform information, version metadata display, verified legal policy
/// navigation, support and community guidelines links, and copyright notices.
class AboutAndrilScreen extends StatefulWidget {
  const AboutAndrilScreen({
    super.key,
    required this.session,
    this.language,
  });

  final SessionController? session;
  final AppLanguage? language;

  @override
  State<AboutAndrilScreen> createState() => _AboutAndrilScreenState();
}

class _AboutAndrilScreenState extends State<AboutAndrilScreen> {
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

  void _showPolicyDialog(String title, String content, SettingsLocalizations strings) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SettingsStyle.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          title,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: SettingsStyle.text(context),
          ),
        ),
        content: Text(
          content,
          style: const TextStyle(fontSize: 13.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(strings.ok, style: const TextStyle(color: M2Colors.primaryTeal)),
          ),
        ],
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
        title: strings.aboutTitle,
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
                    key: const ValueKey('about-andril-scroll'),
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // App Brand Header
                        Center(
                          child: Column(
                            children: [
                              Container(
                                width: 72,
                                height: 72,
                                decoration: BoxDecoration(
                                  gradient: const LinearGradient(
                                    colors: [Color(0xFF0F766E), Color(0xFF0D9488)],
                                    begin: Alignment.topLeft,
                                    end: Alignment.bottomRight,
                                  ),
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: const Color(0xFF0F766E).withValues(alpha: 0.25),
                                      blurRadius: 14,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                child: const Icon(
                                  Icons.hub_rounded,
                                  color: Colors.white,
                                  size: 40,
                                ),
                              ),
                              const SizedBox(height: 14),
                              Text(
                                'ANDRIL',
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.5,
                                  color: SettingsStyle.text(context),
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                strings.appVersion,
                                key: const ValueKey('about-version-text'),
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: isDark
                                      ? Theme.of(context).colorScheme.onSurfaceVariant
                                      : const Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 24),
                                child: Text(
                                  strings.appTagline,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    fontSize: 13,
                                    height: 1.35,
                                    color: isDark
                                        ? Theme.of(context).colorScheme.onSurfaceVariant
                                        : const Color(0xFF475569),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        // Legal & Policies Section
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            strings.legalAndPolicies,
                            style: M2Typography.infoText.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Theme.of(context).colorScheme.onSurfaceVariant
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
                              _AboutTile(
                                key: const ValueKey('tile-terms-of-service'),
                                icon: Icons.description_outlined,
                                title: strings.termsOfService,
                                onTap: () => _showPolicyDialog(
                                  strings.termsOfService,
                                  'ANDRIL Terms of Service govern platform membership, community integrity, module boundaries, and service availability.',
                                  strings,
                                ),
                              ),
                              const Divider(height: 1, thickness: 0.8),
                              _AboutTile(
                                key: const ValueKey('tile-privacy-policy-doc'),
                                icon: Icons.shield_outlined,
                                title: strings.privacyPolicyDoc,
                                onTap: () => _showPolicyDialog(
                                  strings.privacyPolicyDoc,
                                  'ANDRIL Privacy Policy establishes our data protection rules, zero cross-module data sharing, and user privacy rights.',
                                  strings,
                                ),
                              ),
                              const Divider(height: 1, thickness: 0.8),
                              _AboutTile(
                                key: const ValueKey('tile-community-guidelines'),
                                icon: Icons.people_outline_rounded,
                                title: strings.communityGuidelines,
                                onTap: () => _showPolicyDialog(
                                  strings.communityGuidelines,
                                  'Community Guidelines define expected conduct across Learning, Hobbies, and Social interactions to keep ANDRIL safe for everyone.',
                                  strings,
                                ),
                              ),
                              const Divider(height: 1, thickness: 0.8),
                              _AboutTile(
                                key: const ValueKey('tile-open-source-licenses'),
                                icon: Icons.code_rounded,
                                title: strings.openSourceLicenses,
                                onTap: () => _showPolicyDialog(
                                  strings.openSourceLicenses,
                                  'ANDRIL uses open source software libraries including Flutter, Dio, and Supabase under their respective permissive licenses.',
                                  strings,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: M2Spacing.lg),

                        // Support & Feedback Section
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 8),
                          child: Text(
                            strings.supportAndFeedback,
                            style: M2Typography.infoText.copyWith(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w600,
                              color: isDark
                                  ? Theme.of(context).colorScheme.onSurfaceVariant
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
                              _AboutTile(
                                key: const ValueKey('tile-help-center'),
                                icon: Icons.help_outline_rounded,
                                title: strings.helpCenter,
                                onTap: () => _showPolicyDialog(
                                  strings.helpCenter,
                                  'Visit the ANDRIL Help Center for answers to frequently asked questions and guides on using modules.',
                                  strings,
                                ),
                              ),
                              const Divider(height: 1, thickness: 0.8),
                              _AboutTile(
                                key: const ValueKey('tile-contact-support'),
                                icon: Icons.mail_outline_rounded,
                                title: strings.contactSupport,
                                onTap: () => _showPolicyDialog(
                                  strings.contactSupport,
                                  'For account support or safety concerns, contact support@andril.app.',
                                  strings,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        // Copyright Notice
                        Center(
                          child: Text(
                            strings.copyrightNotice,
                            style: TextStyle(
                              fontSize: 12,
                              color: isDark
                                  ? Theme.of(context).colorScheme.onSurfaceVariant
                                  : const Color(0xFF94A3B8),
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

class _AboutTile extends StatelessWidget {
  const _AboutTile({
    super.key,
    required this.icon,
    required this.title,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, size: 20, color: M2Colors.primaryTeal),
            const SizedBox(width: 14),
            Expanded(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w500,
                  color: SettingsStyle.text(context),
                ),
              ),
            ),
            const Icon(
              Icons.chevron_right_rounded,
              size: 20,
              color: Color(0xFF94A3B8),
            ),
          ],
        ),
      ),
    );
  }
}
