import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../app/themes/shared_core/components/m2_buttons.dart';
import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';
import '../../language_selection/data/repositories/account_language_preference_repository.dart';
import '../../language_selection/data/repositories/shared_prefs_language_preference_repository.dart';
import '../../language_selection/domain/models/app_language.dart';
import '../../language_selection/domain/repositories/language_preference_repository.dart';
import '../localization/settings_localizations.dart';
import '../viewmodels/settings_access_controller.dart';
import '../widgets/settings_components.dart';
import '../widgets/settings_info_banner.dart';
import '../widgets/settings_top_banner.dart';

/// Screen SET-02 — Language Settings.
///
/// Implements interface language selection across supported languages (EN, TA, SI),
/// integrates with [LanguagePreferenceRepository], and preserves truthful local-only
/// persistence semantics until backend account synchronization in SET-B.2.
class LanguageSettingsScreen extends StatefulWidget {
  const LanguageSettingsScreen({
    super.key,
    required this.session,
    this.language,
    this.repository,
  });

  final SessionController? session;
  final AppLanguage? language;
  final LanguagePreferenceRepository? repository;

  @override
  State<LanguageSettingsScreen> createState() => _LanguageSettingsScreenState();
}

class _LanguageSettingsScreenState extends State<LanguageSettingsScreen> {
  SettingsAccessController? _access;
  late final LanguagePreferenceRepository _repository;
  late AppLanguage _selectedLanguage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final session = widget.session;
    LanguagePreferenceRepository? resolvedRepository = widget.repository;
    if (resolvedRepository == null &&
        session != null &&
        session.supportsBackend) {
      try {
        resolvedRepository = AccountLanguagePreferenceRepository(
          api: AndrilApiClient(AppConfig.fromEnvironment(), session),
          session: session,
          mode: 'settings',
        );
      } catch (_) {
        resolvedRepository = null;
      }
    }
    _repository =
        resolvedRepository ?? SharedPrefsLanguagePreferenceRepository();
    _selectedLanguage = widget.language ?? AppLanguage.english;

    if (session != null) {
      _access = SettingsAccessController(session)..addListener(_changed);
    }
    _loadSavedLanguage();
  }

  Future<void> _loadSavedLanguage() async {
    try {
      final savedCode = await _repository.getSavedLanguage();
      if (savedCode != null && mounted) {
        setState(() {
          _selectedLanguage = AppLanguage.fromCode(savedCode);
        });
      }
    } catch (_) {
      // Fallback gracefully to default selection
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

  Future<void> _handleSave() async {
    if (_isSaving) return;
    setState(() => _isSaving = true);
    try {
      await _repository.saveLanguage(_selectedLanguage.code);
      if (!mounted) return;
      final strings = SettingsLocalizations(_selectedLanguage);
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(strings.languageSavedSuccess),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Failed to save language preference.'),
            behavior: SnackBarBehavior.floating,
          ),
        );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = SettingsLocalizations(_selectedLanguage);
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Scaffold(
      backgroundColor: isDark
          ? Theme.of(context).colorScheme.surface
          : SettingsStyle.background,
      appBar: SettingsHeader(
        title: strings.languageTitle,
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
                    key: const ValueKey('language-settings-scroll'),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Globe Icon Banner
                        SettingsTopBanner(
                          icon: Icons.language,
                          subtitle: strings.chooseLanguageSubtitle,
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // App Language Card
                        Material(
                          color: SettingsStyle.surface(context),
                          borderRadius: SettingsStyle.radius,
                          clipBehavior: Clip.antiAlias,
                          elevation: isDark ? 0 : 1,
                          shadowColor: Colors.black.withValues(alpha: 0.04),
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.appLanguageSection,
                                  style: M2Typography.cardTitle.copyWith(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: SettingsStyle.text(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  strings.selectInterfaceLanguage,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: isDark
                                        ? Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                const Divider(height: 1, thickness: 0.8),

                                // English
                                _LanguageRadioTile(
                                  key: const ValueKey('lang-radio-en'),
                                  title: 'English',
                                  nativeName: 'English',
                                  isSelected:
                                      _selectedLanguage == AppLanguage.english,
                                  onTap: () => setState(() =>
                                      _selectedLanguage = AppLanguage.english),
                                ),
                                const Divider(height: 1, thickness: 0.8),

                                // Tamil
                                _LanguageRadioTile(
                                  key: const ValueKey('lang-radio-ta'),
                                  title: 'Tamil',
                                  nativeName: 'தமிழ்',
                                  isSelected:
                                      _selectedLanguage == AppLanguage.tamil,
                                  onTap: () => setState(() =>
                                      _selectedLanguage = AppLanguage.tamil),
                                ),
                                const Divider(height: 1, thickness: 0.8),

                                // Sinhala
                                _LanguageRadioTile(
                                  key: const ValueKey('lang-radio-si'),
                                  title: 'Sinhala',
                                  nativeName: 'සිංහල',
                                  isSelected:
                                      _selectedLanguage == AppLanguage.sinhala,
                                  onTap: () => setState(() =>
                                      _selectedLanguage = AppLanguage.sinhala),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: M2Spacing.lg),

                        // Info Banner 1: Applies across all 3 modules
                        SettingsInfoBanner(
                          icon: Icons.info_outline,
                          message: strings.languageAppliesToAll,
                        ),
                        const SizedBox(height: M2Spacing.md),

                        // Info Banner 2: Private messages not auto-translated
                        SettingsInfoBanner(
                          icon: Icons.lock_outline,
                          message: strings.languageNoAutoTranslate,
                        ),
                        const SizedBox(height: M2Spacing.md),

                        // Preference stored notice card
                        Material(
                          color: SettingsStyle.surface(context),
                          borderRadius: SettingsStyle.radius,
                          clipBehavior: Clip.antiAlias,
                          elevation: isDark ? 0 : 1,
                          shadowColor: Colors.black.withValues(alpha: 0.04),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            child: Row(
                              children: [
                                Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(
                                    color: isDark
                                        ? Theme.of(context)
                                            .colorScheme
                                            .surfaceContainerHighest
                                        : const Color(0xFFE6F7F5),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Icons.check,
                                    size: 20,
                                    color: M2Colors.primaryTeal,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        strings.languagePreference,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: SettingsStyle.text(context),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        strings.languageStoredNotice,
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: isDark
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        // Save Language Button
                        M2PrimaryButton(
                          key: const ValueKey('save-language-button'),
                          text: strings.saveLanguage,
                          showArrow: false,
                          isLoading: _isSaving,
                          onPressed: _handleSave,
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

class _LanguageRadioTile extends StatelessWidget {
  const _LanguageRadioTile({
    super.key,
    required this.title,
    required this.nativeName,
    required this.isSelected,
    required this.onTap,
  });

  final String title;
  final String nativeName;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final textCol = SettingsStyle.text(context);
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          children: [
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
                    nativeName,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ],
              ),
            ),
            Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? M2Colors.primaryTeal
                      : const Color(0xFFCBD5E1),
                  width: isSelected ? 6.5 : 1.8,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
