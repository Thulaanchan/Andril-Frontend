import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../common/chat/domain/module_config.dart';
import '../../../common/safety_reporting/presentation/safety_report_screen.dart';
import '../data/social_safety_repository.dart';

/// Connects [SafetyReportScreen] to [ISocialSafetyRepository] for Social (Dating).
///
/// Preserves an idempotent [reportId] across retries for the same target,
/// suppresses late results if authorization changes, and wires authorized
/// report status lookup, block/unblock, and optional operator restriction controls.
class SocialSafetyReportHost extends StatefulWidget {
  const SocialSafetyReportHost({
    super.key,
    required this.repository,
    required this.targetProfileId,
    required this.targetLabel,
    required this.isAuthorized,
    required this.authorizationChanges,
    this.reportedResourceType = SocialReportedResourceType.socialProfile,
    this.allowOperatorRestrictionControls = false,
    this.initiallyBlocked = false,
  });

  final ISocialSafetyRepository repository;
  final String targetProfileId;
  final String targetLabel;
  final bool Function() isAuthorized;
  final Listenable authorizationChanges;
  final SocialReportedResourceType reportedResourceType;
  final bool allowOperatorRestrictionControls;
  final bool initiallyBlocked;

  @override
  State<SocialSafetyReportHost> createState() => _SocialSafetyReportHostState();
}

class _SocialSafetyReportHostState extends State<SocialSafetyReportHost> {
  String? _pendingReportId;
  String? _submittedReportId;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    widget.authorizationChanges.addListener(_onAuthorizationChanged);
  }

  @override
  void didUpdateWidget(covariant SocialSafetyReportHost oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.authorizationChanges != widget.authorizationChanges) {
      oldWidget.authorizationChanges.removeListener(_onAuthorizationChanged);
      widget.authorizationChanges.addListener(_onAuthorizationChanged);
    }
    if (oldWidget.targetProfileId != widget.targetProfileId) {
      _resetState();
    }
  }

  @override
  void dispose() {
    widget.authorizationChanges.removeListener(_onAuthorizationChanged);
    _generation++;
    super.dispose();
  }

  void _resetState() {
    _generation++;
    _pendingReportId = null;
    _submittedReportId = null;
  }

  void _onAuthorizationChanged() {
    if (!mounted) return;
    if (!widget.isAuthorized()) {
      setState(_resetState);
    }
  }

  Future<bool> _handleSubmit(SafetyReportDraft draft) async {
    if (!widget.isAuthorized() ||
        draft.module != AndrilModuleType.social ||
        draft.targetId != widget.targetProfileId) {
      return false;
    }
    final generation = _generation;
    final reportId = _pendingReportId ??= const Uuid().v4();
    final result = await widget.repository.submitReport(
      reportId: reportId,
      reportedResourceId: draft.targetId,
      reportedResourceType: widget.reportedResourceType,
    );
    if (!mounted || generation != _generation || !widget.isAuthorized()) {
      return false;
    }
    if (result.isSuccess && result.data != null) {
      _submittedReportId = result.data!.reportId;
      _pendingReportId = null;
      return true;
    }
    return false;
  }

  Future<String?> _handleCheckReportStatus() async {
    final reportId = _submittedReportId;
    if (reportId == null || !widget.isAuthorized()) return null;
    final generation = _generation;
    final result = await widget.repository.getReportStatus(reportId: reportId);
    if (!mounted || generation != _generation || !widget.isAuthorized()) {
      return null;
    }
    if (result.isSuccess && result.data != null) {
      final receipt = result.data!;
      return 'Report ${receipt.reportId} recorded (${receipt.moduleScope}).';
    }
    return switch (result.failureType) {
      SocialSafetyFailureType.notFound => 'Report not found.',
      SocialSafetyFailureType.forbidden ||
      SocialSafetyFailureType.unauthorized ||
      SocialSafetyFailureType.sessionExpired =>
        'Access to this report is not authorized.',
      _ => null,
    };
  }

  Future<bool> _handleBlock(String targetId) async {
    if (!widget.isAuthorized() || targetId != widget.targetProfileId) {
      return false;
    }
    final generation = _generation;
    final result = await widget.repository.blockProfile(
      targetProfileId: targetId,
    );
    if (!mounted || generation != _generation || !widget.isAuthorized()) {
      return false;
    }
    return result.isSuccess;
  }

  Future<bool> _handleUnblock(String targetId) async {
    if (!widget.isAuthorized() || targetId != widget.targetProfileId) {
      return false;
    }
    final generation = _generation;
    final result = await widget.repository.unblockProfile(
      targetProfileId: targetId,
    );
    if (!mounted || generation != _generation || !widget.isAuthorized()) {
      return false;
    }
    return result.isSuccess;
  }

  Future<bool> _handleSetRestriction(String targetId, bool restricted) async {
    if (!widget.isAuthorized() || targetId != widget.targetProfileId) {
      return false;
    }
    final generation = _generation;
    final result = await widget.repository.setRestriction(
      targetProfileId: targetId,
      restricted: restricted,
    );
    if (!mounted || generation != _generation || !widget.isAuthorized()) {
      return false;
    }
    return result.isSuccess;
  }

  @override
  Widget build(BuildContext context) {
    final authorized = widget.isAuthorized();
    return SafetyReportScreen(
      module: AndrilModuleType.social,
      targetId: authorized ? widget.targetProfileId : '',
      targetLabel: widget.targetLabel,
      initiallyBlocked: widget.initiallyBlocked,
      onSubmit: authorized ? _handleSubmit : null,
      onCheckReportStatus: authorized ? _handleCheckReportStatus : null,
      onBlock: authorized ? _handleBlock : null,
      onUnblock: authorized ? _handleUnblock : null,
      onSetRestriction:
          authorized && widget.allowOperatorRestrictionControls
              ? _handleSetRestriction
              : null,
    );
  }
}
