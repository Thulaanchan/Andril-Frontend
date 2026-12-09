import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../app/themes/shared_core/colors/m2_colors.dart';
import '../../../app/themes/shared_core/spacing/m2_spacing.dart';
import '../../../app/themes/shared_core/typography/m2_typography.dart';
import '../../../core/security/session/session_controller.dart';
import '../../account/account_handoff_controller.dart';
import '../../language_selection/domain/models/app_language.dart';
import '../../module_switching/domain/module_lifecycle_repository.dart';
import '../localization/settings_localizations.dart';
import '../viewmodels/settings_access_controller.dart';
import '../widgets/settings_components.dart';
import '../widgets/settings_info_banner.dart';
import '../widgets/settings_module_card.dart';
import '../widgets/settings_top_banner.dart';

/// Screen SET-01 — Manage Modules: Learning, Hobbies & Social.
///
/// Complies with SET-B.1 / Part 3 rules:
/// - Authoritative display of the three ANDRIL modules.
/// - Prevents unauthorized lifecycle activation or bypass to Module Home.
/// - Connects module switching, first-time activation, reactivation, and deactivation
///   to canonical backend contracts via [AccountHandoffController].
class ManageModulesScreen extends StatefulWidget {
  const ManageModulesScreen({
    super.key,
    required this.session,
    this.language,
    this.handoff,
  });

  final SessionController? session;
  final AppLanguage? language;
  final AccountHandoffController? handoff;

  @override
  State<ManageModulesScreen> createState() => _ManageModulesScreenState();
}

class _ManageModulesScreenState extends State<ManageModulesScreen> {
  SettingsAccessController? _access;
  bool _busy = false;

  AccountHandoffController? get _handoff {
    if (widget.handoff != null) return widget.handoff;
    try {
      return Provider.of<AccountHandoffController?>(context, listen: false);
    } catch (_) {
      return null;
    }
  }

  @override
  void initState() {
    super.initState();
    final session = widget.session;
    if (session != null) {
      _access = SettingsAccessController(session)..addListener(_changed);
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final handoff = _handoff;
      if (handoff != null) {
        unawaited(handoff.refreshModuleStatuses());
      }
    });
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
        SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
      );
  }

  Future<bool> _confirmSocialOptIn(SettingsLocalizations strings) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(strings.socialTitle),
        content: const Text(
          'Social requires 18+ eligibility and your explicit opt-in. '
          'Your Social profile remains private and separate from Learning and Hobbies.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Opt In & Continue'),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<bool> _confirmDeactivate(
    String moduleTitle,
    SettingsLocalizations strings,
  ) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('Deactivate $moduleTitle?'),
        content: Text(strings.reactivationPeriodDesc),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(strings.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Deactivate'),
          ),
        ],
      ),
    );
    return result == true;
  }

  Future<void> _switchOrActivate(
    String moduleId,
    AccountHandoffController? handoff,
    SettingsLocalizations strings,
  ) async {
    if (handoff == null) {
      _showAdvisory(strings.moduleLifecycleUnavailable);
      return;
    }
    if (_busy || handoff.switching) return;
    final currentState = handoff.moduleStatuses?.entryFor(moduleId).state;
    var socialOptIn = handoff.socialOptedIn;
    if (moduleId == 'social' &&
        !socialOptIn &&
        (currentState == ModuleLifecycleState.neverActivated ||
            currentState == ModuleLifecycleState.inactive ||
            currentState == null)) {
      final confirmed = await _confirmSocialOptIn(strings);
      if (!mounted || !confirmed) return;
      socialOptIn = true;
    }
    setState(() => _busy = true);
    try {
      final result = await handoff.switchModule(
        moduleId,
        socialOptIn: socialOptIn,
      );
      if (!mounted) return;
      switch (result.status) {
        case ModuleSwitchStatus.authorized:
        case ModuleSwitchStatus.needsProfileSetup:
        case ModuleSwitchStatus.needsModuleSetup:
          Navigator.of(context).popUntil((route) => route.isFirst);
        case ModuleSwitchStatus.ineligible:
        case ModuleSwitchStatus.denied:
        case ModuleSwitchStatus.unavailable:
          _showAdvisory(result.message ?? strings.unavailable);
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _handleModuleToggle(
    String moduleId,
    bool targetActive,
    AccountHandoffController? handoff,
    SettingsLocalizations strings,
  ) async {
    if (handoff == null) {
      _showAdvisory(strings.moduleLifecycleUnavailable);
      return;
    }
    if (_busy || handoff.switching) return;
    if (targetActive) {
      await _switchOrActivate(moduleId, handoff, strings);
      return;
    }
    final title = switch (moduleId) {
      'learning' => strings.learningTitle,
      'hobbies' => strings.hobbiesTitle,
      'social' => strings.socialTitle,
      _ => moduleId,
    };
    final confirmed = await _confirmDeactivate(title, strings);
    if (!mounted || !confirmed) return;
    setState(() => _busy = true);
    try {
      final ok = await handoff.deactivateModule(moduleId);
      if (!mounted) return;
      _showAdvisory(
        ok ? '$title deactivated.' : strings.moduleLifecycleUnavailable,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _statusLabelFor(
    String moduleId,
    ModuleLifecycleState state,
    String? activeModule,
    SettingsLocalizations strings,
  ) {
    if (activeModule == moduleId && state == ModuleLifecycleState.active) {
      return '${strings.active} (Current)';
    }
    return switch (state) {
      ModuleLifecycleState.active => strings.active,
      ModuleLifecycleState.inactive => 'Inactive',
      ModuleLifecycleState.neverActivated => strings.notActivated,
      ModuleLifecycleState.unknown =>
        activeModule == moduleId ? strings.active : strings.notActivated,
    };
  }

  @override
  Widget build(BuildContext context) {
    final strings = widget.language == null
        ? SettingsLocalizations.of(context)
        : SettingsLocalizations(widget.language!);
    AccountHandoffController? handoff = widget.handoff;
    if (handoff == null) {
      try {
        handoff = context.watch<AccountHandoffController?>();
      } catch (_) {
        handoff = null;
      }
    }
    final activeModule = handoff?.activeModule;
    final learningState =
        handoff?.moduleStatuses?.learning.state ??
        (handoff == null || activeModule == 'learning'
            ? ModuleLifecycleState.active
            : ModuleLifecycleState.unknown);
    final hobbiesState =
        handoff?.moduleStatuses?.hobbies.state ??
        (activeModule == 'hobbies'
            ? ModuleLifecycleState.active
            : ModuleLifecycleState.neverActivated);
    final socialState =
        handoff?.moduleStatuses?.social.state ??
        (activeModule == 'social'
            ? ModuleLifecycleState.active
            : ModuleLifecycleState.neverActivated);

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
                          statusLabel: _statusLabelFor(
                            'learning',
                            learningState,
                            activeModule,
                            strings,
                          ),
                          statusTextColor:
                              learningState == ModuleLifecycleState.active
                              ? const Color(0xFF16A34A)
                              : const Color(0xFF64748B),
                          statusBgColor:
                              learningState == ModuleLifecycleState.active
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFF1F5F9),
                          isActive:
                              learningState == ModuleLifecycleState.active,
                          onToggle: (val) => _handleModuleToggle(
                            'learning',
                            val,
                            handoff,
                            strings,
                          ),
                          onTap: () =>
                              _switchOrActivate('learning', handoff, strings),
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
                          statusLabel: _statusLabelFor(
                            'hobbies',
                            hobbiesState,
                            activeModule,
                            strings,
                          ),
                          statusTextColor:
                              hobbiesState == ModuleLifecycleState.active
                              ? const Color(0xFF16A34A)
                              : const Color(0xFF64748B),
                          statusBgColor:
                              hobbiesState == ModuleLifecycleState.active
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFF1F5F9),
                          isActive: hobbiesState == ModuleLifecycleState.active,
                          onToggle: (val) => _handleModuleToggle(
                            'hobbies',
                            val,
                            handoff,
                            strings,
                          ),
                          onTap: () =>
                              _switchOrActivate('hobbies', handoff, strings),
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
                          statusLabel: _statusLabelFor(
                            'social',
                            socialState,
                            activeModule,
                            strings,
                          ),
                          statusTextColor:
                              socialState == ModuleLifecycleState.active
                              ? const Color(0xFF16A34A)
                              : const Color(0xFFE11D48),
                          statusBgColor:
                              socialState == ModuleLifecycleState.active
                              ? const Color(0xFFDCFCE7)
                              : const Color(0xFFFFE4E6),
                          isActive: socialState == ModuleLifecycleState.active,
                          onToggle: (val) => _handleModuleToggle(
                            'social',
                            val,
                            handoff,
                            strings,
                          ),
                          onTap: () =>
                              _switchOrActivate('social', handoff, strings),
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
                              horizontal: 16,
                              vertical: 12,
                            ),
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
                                  description:
                                      strings.independentAndPrivateDesc,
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
