import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../app/themes/shared_core/components/m2_buttons.dart';
import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';
import '../../../core/security/session/session_controller.dart';
import '../../language_selection/domain/models/app_language.dart';
import '../localization/settings_localizations.dart';
import '../viewmodels/settings_access_controller.dart';
import '../widgets/settings_components.dart';
import '../widgets/settings_top_banner.dart';

/// Screen SET-10 — Invite Friends.
///
/// Implements referral code presentation, clipboard copying, sharing interactions,
/// how-it-works informational progression, and graceful local functionality.
class InviteFriendsScreen extends StatefulWidget {
  const InviteFriendsScreen({
    super.key,
    required this.session,
    this.language,
    this.referralCode,
  });

  final SessionController? session;
  final AppLanguage? language;
  final String? referralCode;

  @override
  State<InviteFriendsScreen> createState() => _InviteFriendsScreenState();
}

class _InviteFriendsScreenState extends State<InviteFriendsScreen> {
  SettingsAccessController? _access;
  late final String _code;

  @override
  void initState() {
    super.initState();
    _code = widget.referralCode ?? 'ANDRIL-V15';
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

  void _copyToClipboard(String text, String successMessage) {
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context)
      ..removeCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(successMessage),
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
    final inviteLink = 'https://andril.app/join/$_code';

    return Scaffold(
      backgroundColor: isDark
          ? Theme.of(context).colorScheme.surface
          : SettingsStyle.background,
      appBar: SettingsHeader(
        title: strings.inviteFriendsTitle,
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
                    key: const ValueKey('invite-friends-scroll'),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Screen Banner with Gift / Share Icon
                        SettingsTopBanner(
                          icon: Icons.card_giftcard_rounded,
                          title: strings.inviteFriendsTitle,
                          subtitle: strings.inviteFriendsSubtitle,
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // Referral Code Card
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: SettingsStyle.surface(context),
                            borderRadius: SettingsStyle.radius,
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFE2E8F0),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.03),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                strings.yourReferralCode,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Theme.of(context).colorScheme.onSurfaceVariant
                                      : const Color(0xFF64748B),
                                ),
                              ),
                              const SizedBox(height: 10),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 20, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerHighest
                                      : const Color(0xFFE6F7F5),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: M2Colors.primaryTeal.withValues(alpha: 0.3),
                                    style: BorderStyle.solid,
                                  ),
                                ),
                                child: Text(
                                  _code,
                                  key: const ValueKey('referral-code-text'),
                                  style: const TextStyle(
                                    fontSize: 22,
                                    letterSpacing: 2,
                                    fontWeight: FontWeight.bold,
                                    color: M2Colors.primaryTeal,
                                  ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              OutlinedButton.icon(
                                key: const ValueKey('copy-referral-code-button'),
                                icon: const Icon(Icons.copy_rounded, size: 16),
                                label: Text(strings.copyCode),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: M2Colors.primaryTeal,
                                  side: const BorderSide(color: M2Colors.primaryTeal),
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 24, vertical: 12),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                ),
                                onPressed: () =>
                                    _copyToClipboard(_code, strings.codeCopied),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: M2Spacing.lg),

                        // Invitation Link Card
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: SettingsStyle.surface(context),
                            borderRadius: SettingsStyle.radius,
                            border: Border.all(
                              color: isDark
                                  ? const Color(0xFF334155)
                                  : const Color(0xFFE2E8F0),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                strings.shareLink,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: SettingsStyle.text(context),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                                decoration: BoxDecoration(
                                  color: isDark
                                      ? Theme.of(context)
                                          .colorScheme
                                          .surfaceContainerHighest
                                      : const Color(0xFFF8FAFC),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        inviteLink,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          color: Color(0xFF64748B),
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    IconButton(
                                      key: const ValueKey('copy-link-button'),
                                      icon: const Icon(Icons.copy_rounded, size: 18),
                                      color: M2Colors.primaryTeal,
                                      onPressed: () => _copyToClipboard(
                                          inviteLink, strings.linkCopied),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 12),
                              M2PrimaryButton(
                                key: const ValueKey('share-invitation-button'),
                                text: strings.shareVia,
                                onPressed: () => _copyToClipboard(
                                    inviteLink, strings.linkCopied),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        // How It Works Section
                        Padding(
                          padding: const EdgeInsets.only(left: 4, bottom: 10),
                          child: Text(
                            strings.howReferralsWork,
                            style: M2Typography.cardTitle.copyWith(
                              fontSize: 16.5,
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
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                _StepItem(
                                  number: '1',
                                  text: strings.referralStep1,
                                ),
                                const Divider(height: 20, thickness: 0.8),
                                _StepItem(
                                  number: '2',
                                  text: strings.referralStep2,
                                ),
                                const Divider(height: 20, thickness: 0.8),
                                _StepItem(
                                  number: '3',
                                  text: strings.referralStep3,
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

class _StepItem extends StatelessWidget {
  const _StepItem({required this.number, required this.text});
  final String number;
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 24,
          height: 24,
          decoration: const BoxDecoration(
            color: Color(0xFFE6F7F5),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: M2Colors.primaryTeal,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.4,
              color: Color(0xFF475569),
            ),
          ),
        ),
      ],
    );
  }
}
