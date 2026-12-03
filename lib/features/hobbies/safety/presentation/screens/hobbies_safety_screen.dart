import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_colors.dart';
import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/hobbies_motion.dart';

import '../../domain/entities/hobbies_safety_models.dart';

enum HobbiesSafetyScreenState {
  unavailable,
  loading,
  ready,
  error,
  accessDenied,
}

/// Hobbies Safety, Moderation & Blocked Users Screen (`CF-14` / H44, H50-H54).
class HobbiesSafetyScreen extends StatefulWidget {
  const HobbiesSafetyScreen({
    super.key,
    this.screenState = HobbiesSafetyScreenState.unavailable,
    this.blockedMembers = const <HobbiesBlockedMember>[],
    this.privacySummary = const HobbiesPrivacyIsolationSummary(),
    this.onSubmitReport,
    this.onUnblockMember,
    this.onRetry,
    this.errorMessage,
  });

  final HobbiesSafetyScreenState screenState;
  final List<HobbiesBlockedMember> blockedMembers;
  final HobbiesPrivacyIsolationSummary privacySummary;
  final Future<bool> Function(HobbiesSafetyReportDraft)? onSubmitReport;
  final ValueChanged<HobbiesBlockedMember>? onUnblockMember;
  final VoidCallback? onRetry;
  final String? errorMessage;

  @override
  State<HobbiesSafetyScreen> createState() => _HobbiesSafetyScreenState();
}

class _HobbiesSafetyScreenState extends State<HobbiesSafetyScreen> {
  final TextEditingController _targetController = TextEditingController();
  final TextEditingController _detailsController = TextEditingController();
  HobbiesSafetyReportReason _reason = HobbiesSafetyReportReason.harassment;
  String? _statusMessage;
  bool _submitting = false;

  @override
  void dispose() {
    _targetController.dispose();
    _detailsController.dispose();
    super.dispose();
  }

  Future<void> _submitReport() async {
    if (_submitting) return;
    final target = _targetController.text.trim();
    final details = _detailsController.text.trim();
    if (target.isEmpty || details.isEmpty) {
      setState(() {
        _statusMessage = 'Enter a member/content identifier and details.';
      });
      return;
    }
    if (widget.onSubmitReport == null ||
        widget.screenState != HobbiesSafetyScreenState.ready) {
      setState(() {
        _statusMessage =
            'Safety report submission is unavailable until moderation API is connected.';
      });
      return;
    }

    setState(() => _submitting = true);
    bool submitted = false;
    try {
      submitted = await widget.onSubmitReport!(HobbiesSafetyReportDraft(
        targetMemberId: target,
        reason: _reason,
        details: details,
      ));
    } catch (_) {
      submitted = false;
    }
    if (!mounted) return;
    if (submitted) {
      _targetController.clear();
      _detailsController.clear();
    }
    setState(() {
      _submitting = false;
      _statusMessage = submitted
          ? 'Report submitted to moderation queue. Thank you for helping keep Hobbies safe.'
          : 'Report could not be submitted. Please try again later.';
    });
  }

  @override
  Widget build(BuildContext context) {
    final bool isAuthorized =
        widget.screenState != HobbiesSafetyScreenState.accessDenied;

    return AndrilHobbiesScaffold(
      title: 'Safety & Community',
      body: HobbiesAnimatedStateSwitcher(
        isAuthorized: isAuthorized,
        child: switch (widget.screenState) {
          HobbiesSafetyScreenState.loading => const Center(
              key: ValueKey<String>('safety_loading'),
              child: CircularProgressIndicator(color: HobbiesColors.primary),
            ),
          HobbiesSafetyScreenState.accessDenied =>
            const HobbiesStatusNoticeCard(
              key: ValueKey<String>('safety_denied'),
              icon: Icons.lock_outline_rounded,
              iconColor: HobbiesTheme.errorColor,
              title: 'Safety Settings Restricted',
              message: 'Safety settings restricted for this account.',
            ),
          HobbiesSafetyScreenState.error => HobbiesStatusNoticeCard(
              key: const ValueKey<String>('safety_error'),
              icon: Icons.error_outline_rounded,
              iconColor: HobbiesTheme.errorColor,
              title: 'Unable to Load Safety',
              message: widget.errorMessage ?? 'Unable to load safety settings.',
              actionLabel: widget.onRetry != null ? 'Retry' : null,
              onAction: widget.onRetry,
            ),
          _ => ListView(
              key: const ValueKey<String>('safety_content'),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
              children: <Widget>[
                if (widget.screenState == HobbiesSafetyScreenState.unavailable)
                  Container(
                    key: const Key('hobbies_safety_unavailable_banner'),
                    margin: const EdgeInsets.only(bottom: 12),
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFEF3C7),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: const Color(0xFFF59E0B)),
                    ),
                    child: const Text(
                      'Safety & Privacy backend endpoints are gated/unavailable in this environment. Reporting and unblock mutations require server connection.',
                      style:
                          TextStyle(fontSize: 12.5, color: Color(0xFF78350F)),
                    ),
                  ),
                HobbiesSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Community Standards (H50)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: HobbiesTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Respect fellow hobbyists, submit genuine in-app map photos, never impersonate others, and respect club rules.',
                        style: TextStyle(
                          fontSize: 13,
                          color: HobbiesTheme.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Module Isolation: ${widget.privacySummary.hideFromLearningAndSocial ? "Enforced (Hobbies isolated from Learning & Social)" : "Pending"}',
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: HobbiesColors.primary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                HobbiesSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Report Member or Content (H51)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: HobbiesTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('hobbies_safety_target_field'),
                        controller: _targetController,
                        decoration: const InputDecoration(
                          labelText: 'Member or Content ID',
                        ),
                      ),
                      const SizedBox(height: 10),
                      DropdownButtonFormField<HobbiesSafetyReportReason>(
                        initialValue: _reason,
                        isExpanded: true,
                        decoration: const InputDecoration(labelText: 'Reason'),
                        items: HobbiesSafetyReportReason.values
                            .map(
                              (r) =>
                                  DropdownMenuItem<HobbiesSafetyReportReason>(
                                value: r,
                                child: Text(
                                  r.label,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                            )
                            .toList(growable: false),
                        onChanged: (value) {
                          if (value != null) setState(() => _reason = value);
                        },
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        key: const Key('hobbies_safety_details_field'),
                        controller: _detailsController,
                        maxLines: 3,
                        decoration: const InputDecoration(
                          labelText: 'Incident Details',
                        ),
                      ),
                      const SizedBox(height: 12),
                      if (_statusMessage != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Text(
                            _statusMessage!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: HobbiesColors.primary,
                            ),
                          ),
                        ),
                      ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: 48),
                        child: SizedBox(
                          width: double.infinity,
                          child: FilledButton(
                            key: const Key('hobbies_safety_submit_report'),
                            onPressed: _submitting ? null : _submitReport,
                            child: const Text('Submit Report'),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                HobbiesSurfaceCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      const Text(
                        'Blocked Members (H52)',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: HobbiesTheme.textDark,
                        ),
                      ),
                      const SizedBox(height: 8),
                      if (widget.blockedMembers.isEmpty)
                        const Text(
                          'No members blocked in Hobbies.',
                          style: TextStyle(color: HobbiesTheme.textSecondary),
                        )
                      else
                        for (final member in widget.blockedMembers)
                          ListTile(
                            contentPadding: EdgeInsets.zero,
                            title: Text(member.displayName),
                            subtitle: Text(member.hobbyLabel),
                            trailing: TextButton(
                              onPressed: widget.onUnblockMember != null
                                  ? () => widget.onUnblockMember!(member)
                                  : null,
                              child: const Text('Unblock'),
                            ),
                          ),
                    ],
                  ),
                ),
              ],
            ),
        },
      ),
    );
  }
}
