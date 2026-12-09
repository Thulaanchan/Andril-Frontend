import 'dart:math';

import 'package:flutter/material.dart';

import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../core/constants/app_config.dart';
import '../../../core/network/api_client/andril_api_client.dart';
import '../../../core/security/session/session_controller.dart';
import '../../account/data/account_repository.dart';
import '../../language_selection/domain/models/app_language.dart';
import '../localization/settings_localizations.dart';
import '../viewmodels/settings_access_controller.dart';
import '../widgets/settings_components.dart';
import '../widgets/settings_top_banner.dart';

/// Screen SET-09 — Delete Account.
///
/// Implements permanent account deletion warning presentation, consequence explanations,
/// strict acknowledgment checkbox verification, "DELETE" confirmation matching,
/// and safe fail-closed behavior for deferred backend operations.
class DeleteAccountScreen extends StatefulWidget {
  const DeleteAccountScreen({
    super.key,
    required this.session,
    this.language,
    this.accountRepository,
  });

  final SessionController? session;
  final AppLanguage? language;
  final AccountRepository? accountRepository;

  @override
  State<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends State<DeleteAccountScreen> {
  SettingsAccessController? _access;
  AccountRepository? _repository;
  AccountLifecycleSnapshot? _lifecycle;
  bool _isLoadingLifecycle = false;
  String? _lifecycleError;
  late final TextEditingController _confirmController;
  bool _acknowledged = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _confirmController = TextEditingController()..addListener(_onTextChanged);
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
        _loadLifecycle();
      }
    }
  }

  Future<void> _loadLifecycle() async {
    final repo = _repository;
    final backendSession = widget.session?.backendSession;
    if (repo == null || backendSession == null) return;
    setState(() {
      _isLoadingLifecycle = true;
      _lifecycleError = null;
    });
    try {
      final snapshot = await repo.getLifecycle(backendSession);
      if (!mounted) return;
      setState(() {
        _lifecycle = snapshot;
        _isLoadingLifecycle = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoadingLifecycle = false;
        _lifecycleError = 'Unable to load account lifecycle status.';
      });
    }
  }

  static String _newRequestKey() {
    final rng = Random.secure();
    final bytes = List<int>.generate(16, (_) => rng.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40;
    bytes[8] = (bytes[8] & 0x3f) | 0x80;
    String hex(int v) => v.toRadixString(16).padLeft(2, '0');
    final h = bytes.map(hex).join();
    return '${h.substring(0, 8)}-${h.substring(8, 12)}-${h.substring(12, 16)}-${h.substring(16, 20)}-${h.substring(20)}';
  }

  Future<void> _runLifecycleTransition(
    Future<AccountLifecycleSnapshot> Function(
      AccountRepository repo,
      BackendSession session,
      int revision,
      String requestKey,
    ) action,
  ) async {
    final repo = _repository;
    final backendSession = widget.session?.backendSession;
    final revision = _lifecycle?.revision;
    if (repo == null ||
        backendSession == null ||
        revision == null ||
        _isSubmitting) {
      return;
    }
    setState(() => _isSubmitting = true);
    try {
      final updated = await action(
        repo,
        backendSession,
        revision,
        _newRequestKey(),
      );
      if (!mounted) return;
      setState(() {
        _lifecycle = updated;
        _isSubmitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context)
        ..removeCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Account lifecycle update failed. Please retry.'),
          ),
        );
    }
  }

  void _onTextChanged() {
    setState(() {});
  }

  void _changed() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  void dispose() {
    _confirmController.removeListener(_onTextChanged);
    _confirmController.dispose();
    _access?.removeListener(_changed);
    _access?.dispose();
    super.dispose();
  }

  bool get _isDeleteAllowed {
    return _acknowledged && _confirmController.text.trim() == 'DELETE';
  }

  void _handleDelete(SettingsLocalizations strings) {
    if (!_isDeleteAllowed || _isSubmitting) return;
    if (_repository != null &&
        widget.session?.backendSession != null &&
        _lifecycle != null) {
      _runLifecycleTransition(
        (repo, session, revision, requestKey) => repo.deleteAccount(
          session,
          requestKey: requestKey,
          expectedRevision: revision,
          confirmDeletion: true,
        ),
      );
      return;
    }

    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: SettingsStyle.surface(context),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: Text(
          strings.deleteAccountTitle,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Color(0xFFEF4444),
          ),
        ),
        content: Text(
          strings.deleteAccountDeferredNotice,
          style: const TextStyle(fontSize: 14, height: 1.4),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(strings.ok),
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
        title: strings.deleteAccountTitle,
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
                    key: const ValueKey('delete-account-scroll'),
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        // Top Screen Banner with Warning Icon
                        SettingsTopBanner(
                          icon: Icons.warning_amber_rounded,
                          title: strings.deleteAccountTitle,
                          subtitle: strings.deleteAccountSubtitle,
                        ),
                        const SizedBox(height: M2Spacing.sm),

                        // Danger Zone Warning Box
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isDark
                                ? const Color(0xFF3B1E22)
                                : const Color(0xFFFEF2F2),
                            borderRadius: SettingsStyle.radius,
                            border: Border.all(
                              color: const Color(0xFFEF4444).withValues(alpha: 0.3),
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(
                                    Icons.error_outline_rounded,
                                    color: Color(0xFFEF4444),
                                    size: 20,
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    strings.deleteWarningHeading,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFFEF4444),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(
                                strings.deleteWarningDesc,
                                style: TextStyle(
                                  fontSize: 13,
                                  height: 1.4,
                                  color: isDark
                                      ? Theme.of(context).colorScheme.onSurfaceVariant
                                      : const Color(0xFF475569),
                                ),
                              ),
                              const SizedBox(height: 12),
                              _ConsequencePoint(text: strings.deleteConsequence1),
                              const SizedBox(height: 6),
                              _ConsequencePoint(text: strings.deleteConsequence2),
                              const SizedBox(height: 6),
                              _ConsequencePoint(text: strings.deleteConsequence3),
                            ],
                          ),
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        // Acknowledgment Checkbox
                        Material(
                          color: SettingsStyle.surface(context),
                          borderRadius: SettingsStyle.radius,
                          child: InkWell(
                            key: const ValueKey('delete-acknowledgment-tile'),
                            onTap: () => setState(() => _acknowledged = !_acknowledged),
                            borderRadius: SettingsStyle.radius,
                            child: Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                              child: Row(
                                children: [
                                  Checkbox(
                                    key: const ValueKey('delete-checkbox'),
                                    value: _acknowledged,
                                    activeColor: const Color(0xFFEF4444),
                                    onChanged: (val) =>
                                        setState(() => _acknowledged = val ?? false),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: Text(
                                      strings.deleteUnderstandCheckbox,
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: SettingsStyle.text(context),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: M2Spacing.lg),

                        // Confirmation Text Prompt
                        Text(
                          strings.deleteConfirmationInstruction,
                          style: TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: SettingsStyle.text(context),
                          ),
                        ),
                        const SizedBox(height: 8),
                        TextField(
                          key: const ValueKey('delete-confirm-input'),
                          controller: _confirmController,
                          decoration: InputDecoration(
                            hintText: 'DELETE',
                            filled: true,
                            fillColor: SettingsStyle.surface(context),
                            contentPadding: const EdgeInsets.symmetric(
                                horizontal: 16, vertical: 14),
                            border: OutlineInputBorder(
                              borderRadius: SettingsStyle.radius,
                              borderSide: BorderSide(
                                color: isDark
                                    ? const Color(0xFF334155)
                                    : const Color(0xFFCBD5E1),
                              ),
                            ),
                            focusedBorder: const OutlineInputBorder(
                              borderRadius: SettingsStyle.radius,
                              borderSide: BorderSide(
                                color: Color(0xFFEF4444),
                                width: 1.5,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: M2Spacing.xl),

                        if (_repository != null &&
                            widget.session?.backendSession != null) ...[
                          _LifecycleStatusCard(
                            lifecycle: _lifecycle,
                            isLoading: _isLoadingLifecycle,
                            isSubmitting: _isSubmitting,
                            error: _lifecycleError,
                            onRetry: _loadLifecycle,
                            onDeactivate: () => _runLifecycleTransition(
                              (repo, session, revision, requestKey) =>
                                  repo.deactivateAccount(
                                session,
                                requestKey: requestKey,
                                expectedRevision: revision,
                              ),
                            ),
                            onReactivate: () => _runLifecycleTransition(
                              (repo, session, revision, requestKey) =>
                                  repo.reactivateAccount(
                                session,
                                requestKey: requestKey,
                                expectedRevision: revision,
                              ),
                            ),
                          ),
                          const SizedBox(height: M2Spacing.md),
                        ],

                        // Action Button
                        ElevatedButton(
                          key: const ValueKey('delete-account-button'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFEF4444),
                            foregroundColor: Colors.white,
                            disabledBackgroundColor: isDark
                                ? const Color(0xFF334155)
                                : const Color(0xFFE2E8F0),
                            disabledForegroundColor: const Color(0xFF94A3B8),
                            padding: const EdgeInsets.symmetric(vertical: 16),
                            shape: const RoundedRectangleBorder(
                              borderRadius: SettingsStyle.radius,
                            ),
                          ),
                          onPressed: _isDeleteAllowed
                              ? () => _handleDelete(strings)
                              : null,
                          child: Text(
                            strings.deletePermanentBtn,
                            style: const TextStyle(
                              fontSize: 15.5,
                              fontWeight: FontWeight.bold,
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

class _ConsequencePoint extends StatelessWidget {
  const _ConsequencePoint({required this.text});
  final String text;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('• ', style: TextStyle(color: Color(0xFFEF4444), fontSize: 14)),
        Expanded(
          child: Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.35,
              color: Color(0xFF64748B),
            ),
          ),
        ),
      ],
    );
  }
}

class _LifecycleStatusCard extends StatelessWidget {
  const _LifecycleStatusCard({
    required this.lifecycle,
    required this.isLoading,
    required this.isSubmitting,
    required this.error,
    required this.onRetry,
    required this.onDeactivate,
    required this.onReactivate,
  });

  final AccountLifecycleSnapshot? lifecycle;
  final bool isLoading;
  final bool isSubmitting;
  final String? error;
  final VoidCallback onRetry;
  final VoidCallback onDeactivate;
  final VoidCallback onReactivate;

  @override
  Widget build(BuildContext context) {
    final isDeactivated = lifecycle != null &&
        lifecycle!.state.toLowerCase() != 'active';
    return Container(
      key: const ValueKey('account-lifecycle-card'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: SettingsStyle.surface(context),
        borderRadius: SettingsStyle.radius,
      ),
      child: isLoading && lifecycle == null
          ? const Center(child: CircularProgressIndicator())
          : error != null && lifecycle == null
              ? Row(
                  children: [
                    Expanded(child: Text(error!)),
                    TextButton(onPressed: onRetry, child: const Text('Retry')),
                  ],
                )
              : lifecycle == null
                  ? const SizedBox.shrink()
                  : Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Lifecycle: ${lifecycle!.state}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                ),
                              ),
                              Text(
                                'Revision ${lifecycle!.revision}',
                                style: const TextStyle(fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                        if (isDeactivated)
                          OutlinedButton(
                            key: const ValueKey('reactivate-account-button'),
                            onPressed: isSubmitting ? null : onReactivate,
                            child: const Text('Reactivate'),
                          )
                        else
                          OutlinedButton(
                            key: const ValueKey('deactivate-account-button'),
                            onPressed: isSubmitting ? null : onDeactivate,
                            child: const Text('Deactivate'),
                          ),
                      ],
                    ),
    );
  }
}
