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
import '../widgets/settings_password_field.dart';
import '../widgets/settings_top_banner.dart';

/// Screen SET-03 — Security & Password.
///
/// Implements Change Password form, client-side input validation, password
/// visibility toggling, sensitive state hygiene, and safe unavailable-state
/// reporting for unconfigured reauthentication operations.
class SecuritySettingsScreen extends StatefulWidget {
  const SecuritySettingsScreen({
    super.key,
    required this.session,
    this.language,
  });

  final SessionController? session;
  final AppLanguage? language;

  @override
  State<SecuritySettingsScreen> createState() => _SecuritySettingsScreenState();
}

class _SecuritySettingsScreenState extends State<SecuritySettingsScreen> {
  SettingsAccessController? _access;

  late final TextEditingController _currentController;
  late final TextEditingController _newController;
  late final TextEditingController _confirmController;

  String? _currentError;
  String? _newError;
  String? _confirmError;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _currentController = TextEditingController();
    _newController = TextEditingController();
    _confirmController = TextEditingController();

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
    // Section 12.5: Never persist or leak sensitive password fields.
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();

    _access?.removeListener(_changed);
    _access?.dispose();
    super.dispose();
  }

  void _handleForgotPassword(SettingsLocalizations strings) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.forgotPassword),
        content: const Text(
          'Password recovery can be initiated from the sign-in screen via authorized email verification.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _handleUpdatePassword(SettingsLocalizations strings) {
    setState(() {
      _currentError = null;
      _newError = null;
      _confirmError = null;
    });

    final currentPass = _currentController.text;
    final newPass = _newController.text;
    final confirmPass = _confirmController.text;

    bool hasError = false;

    if (currentPass.isEmpty) {
      _currentError = strings.passwordCurrentRequired;
      hasError = true;
    }

    if (newPass.length < 8) {
      _newError = strings.passwordLengthError;
      hasError = true;
    }

    if (newPass != confirmPass) {
      _confirmError = strings.passwordMismatchError;
      hasError = true;
    }

    if (hasError) {
      setState(() {});
      return;
    }

    // Section 12.4: A real password change requires verified server reauthentication.
    // In SET-B.1, we prevent false claims of success and explain the deferred requirement.
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(strings.passwordUpdateDeferredNotice),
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
        title: strings.securityTitle,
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
                    key: const ValueKey('security-settings-scroll'),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Screen Banner with Lock Icon
                        SettingsTopBanner(
                          icon: Icons.lock_outline,
                          subtitle: strings.securitySubtitle,
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // Change Password Card
                        Material(
                          color: SettingsStyle.surface(context),
                          borderRadius: SettingsStyle.radius,
                          clipBehavior: Clip.antiAlias,
                          elevation: isDark ? 0 : 1,
                          shadowColor: Colors.black.withValues(alpha: 0.04),
                          child: Padding(
                            padding: const EdgeInsets.all(18),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.changePassword,
                                  style: M2Typography.cardTitle.copyWith(
                                    fontSize: 17,
                                    fontWeight: FontWeight.bold,
                                    color: SettingsStyle.text(context),
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  strings.verifyCurrentPassword,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    color: isDark
                                        ? Theme.of(context)
                                            .colorScheme
                                            .onSurfaceVariant
                                        : const Color(0xFF64748B),
                                  ),
                                ),
                                const SizedBox(height: 16),

                                // Current Password Field
                                SettingsPasswordField(
                                  key: const ValueKey('field-current-password'),
                                  label: strings.currentPassword,
                                  controller: _currentController,
                                  errorText: _currentError,
                                ),
                                const SizedBox(height: 14),

                                // New Password Field
                                SettingsPasswordField(
                                  key: const ValueKey('field-new-password'),
                                  label: strings.newPassword,
                                  controller: _newController,
                                  errorText: _newError,
                                ),
                                const SizedBox(height: 14),

                                // Confirm New Password Field
                                SettingsPasswordField(
                                  key: const ValueKey('field-confirm-password'),
                                  label: strings.confirmNewPassword,
                                  controller: _confirmController,
                                  errorText: _confirmError,
                                  textInputAction: TextInputAction.done,
                                ),
                                const SizedBox(height: 12),

                                // Helper text and Forgot Password link
                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.center,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        strings.passwordRuleHint,
                                        style: TextStyle(
                                          fontSize: 11.5,
                                          color: isDark
                                              ? Theme.of(context)
                                                  .colorScheme
                                                  .onSurfaceVariant
                                              : const Color(0xFF64748B),
                                        ),
                                      ),
                                    ),
                                    TextButton(
                                      key: const ValueKey(
                                          'btn-forgot-password-link'),
                                      onPressed: () =>
                                          _handleForgotPassword(strings),
                                      style: TextButton.styleFrom(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 8),
                                        visualDensity: VisualDensity.compact,
                                      ),
                                      child: Text(
                                        strings.forgotPassword,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: M2Colors.primaryTeal,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: M2Spacing.lg),

                        // Account Protection Card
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
                                    Icons.info_outline,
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
                                        strings.accountProtection,
                                        style: TextStyle(
                                          fontSize: 14.5,
                                          fontWeight: FontWeight.w700,
                                          color: SettingsStyle.text(context),
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        strings.googleSignInNotice,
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

                        // Update Password Button
                        M2PrimaryButton(
                          key: const ValueKey('btn-update-password'),
                          text: strings.updatePassword,
                          showArrow: false,
                          isLoading: _isSubmitting,
                          onPressed: () => _handleUpdatePassword(strings),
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
