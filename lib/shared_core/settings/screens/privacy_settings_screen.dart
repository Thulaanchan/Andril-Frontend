import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';
import '../../account/data/account_repository.dart';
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
    this.accountRepository,
  });

  final SessionController? session;
  final AppLanguage? language;
  final AccountRepository? accountRepository;

  @override
  State<PrivacySettingsScreen> createState() => _PrivacySettingsScreenState();
}

class _PrivacySettingsScreenState extends State<PrivacySettingsScreen> {
  SettingsAccessController? _access;
  AccountRepository? _repository;
  AccountPrivacySettings? _privacySettings;
  bool _isLoadingPrivacy = false;
  bool _isSavingPrivacy = false;
  String? _privacyError;

  @override
  void initState() {
    super.initState();
    final session = widget.session;
    if (session != null) {
      _access = SettingsAccessController(session)..addListener(_changed);
      if (widget.accountRepository != null) {
        _repository = widget.accountRepository;
      } else if (session.supportsBackend) {
        try {
          _repository = AccountRepository(
            AndrilApiClient(AppConfig.fromEnvironment(), session),
          );
        } catch (_) {
          _repository = null;
        }
      }
      if (_repository != null && session.backendSession != null) {
        _loadPrivacySettings();
      }
    }
  }

  Future<void> _loadPrivacySettings() async {
    final repo = _repository;
    final backendSession = widget.session?.backendSession;
    if (repo == null || backendSession == null) return;
    setState(() {
      _isLoadingPrivacy = true;
      _privacyError = null;
    });
    try {
      final loaded = await repo.getPrivacySettings(backendSession);
      if (!mounted) return;
      setState(() {
        _privacySettings = loaded;
        _isLoadingPrivacy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingPrivacy = false;
        _privacyError = 'Unable to load account privacy settings.';
      });
    }
  }

  Future<void> _updatePrivacySettings(AccountPrivacySettings next) async {
    final repo = _repository;
    final backendSession = widget.session?.backendSession;
    if (repo == null || backendSession == null || _isSavingPrivacy) return;
    final previous = _privacySettings;
    setState(() {
      _privacySettings = next;
      _isSavingPrivacy = true;
    });
    try {
      final saved = await repo.updatePrivacySettings(backendSession, next);
      if (!mounted) return;
      setState(() {
        _privacySettings = saved;
        _isSavingPrivacy = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _privacySettings = previous;
        _isSavingPrivacy = false;
      });
      _showAdvisory('Unable to update account privacy settings.');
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
                        if (_repository != null &&
                            widget.session?.backendSession != null) ...[
                          const SizedBox(height: M2Spacing.sm),
                          _AccountPrivacyControlsCard(
                            settings: _privacySettings,
                            isLoading: _isLoadingPrivacy,
                            isSaving: _isSavingPrivacy,
                            error: _privacyError,
                            onRetry: _loadPrivacySettings,
                            onChanged: _updatePrivacySettings,
                          ),
                        ],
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

class _AccountPrivacyControlsCard extends StatelessWidget {
  const _AccountPrivacyControlsCard({
    required this.settings,
    required this.isLoading,
    required this.isSaving,
    required this.error,
    required this.onRetry,
    required this.onChanged,
  });

  final AccountPrivacySettings? settings;
  final bool isLoading;
  final bool isSaving;
  final String? error;
  final VoidCallback onRetry;
  final ValueChanged<AccountPrivacySettings> onChanged;

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Material(
      key: const ValueKey('account-privacy-controls-card'),
      color: SettingsStyle.surface(context),
      borderRadius: SettingsStyle.radius,
      clipBehavior: Clip.antiAlias,
      elevation: isDark ? 0 : 1,
      shadowColor: Colors.black.withValues(alpha: 0.04),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: isLoading && settings == null
            ? const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: CircularProgressIndicator(),
                ),
              )
            : error != null && settings == null
                ? Row(
                    children: [
                      Expanded(
                        child: Text(
                          error!,
                          style: const TextStyle(fontSize: 13),
                        ),
                      ),
                      TextButton(
                        onPressed: onRetry,
                        child: const Text('Retry'),
                      ),
                    ],
                  )
                : settings == null
                    ? const SizedBox.shrink()
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          SwitchListTile(
                            key: const ValueKey('switch-ghost-mode'),
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Ghost Mode'),
                            subtitle: const Text(
                              'Hide online presence and discovery visibility.',
                            ),
                            value: settings!.ghostModeEnabled,
                            onChanged: isSaving
                                ? null
                                : (value) => onChanged(
                                      AccountPrivacySettings(
                                        profileDiscoverability:
                                            settings!.profileDiscoverability,
                                        ghostModeEnabled: value,
                                        directMessagingPolicy:
                                            settings!.directMessagingPolicy,
                                        allowFriendRequests:
                                            settings!.allowFriendRequests,
                                        showActiveModule:
                                            settings!.showActiveModule,
                                      ),
                                    ),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            key: const ValueKey('switch-allow-friend-requests'),
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Allow Friend Requests'),
                            value: settings!.allowFriendRequests,
                            onChanged: isSaving
                                ? null
                                : (value) => onChanged(
                                      AccountPrivacySettings(
                                        profileDiscoverability:
                                            settings!.profileDiscoverability,
                                        ghostModeEnabled:
                                            settings!.ghostModeEnabled,
                                        directMessagingPolicy:
                                            settings!.directMessagingPolicy,
                                        allowFriendRequests: value,
                                        showActiveModule:
                                            settings!.showActiveModule,
                                      ),
                                    ),
                          ),
                          const Divider(height: 1),
                          SwitchListTile(
                            key: const ValueKey('switch-show-active-module'),
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Show Active Module'),
                            value: settings!.showActiveModule,
                            onChanged: isSaving
                                ? null
                                : (value) => onChanged(
                                      AccountPrivacySettings(
                                        profileDiscoverability:
                                            settings!.profileDiscoverability,
                                        ghostModeEnabled:
                                            settings!.ghostModeEnabled,
                                        directMessagingPolicy:
                                            settings!.directMessagingPolicy,
                                        allowFriendRequests:
                                            settings!.allowFriendRequests,
                                        showActiveModule: value,
                                      ),
                                    ),
                          ),
                          const Divider(height: 1),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Profile Discoverability'),
                            subtitle: Text(settings!.profileDiscoverability),
                          ),
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: const Text('Direct Messaging Policy'),
                            subtitle: Text(settings!.directMessagingPolicy),
                          ),
                        ],
                      ),
      ),
    );
  }
}
