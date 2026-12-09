import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import '../../domain/entities/hobbies_club.dart';
import '../../domain/entities/hobbies_club_creation_policy.dart';
import '../../domain/entities/hobbies_club_join_request_preview.dart';
import '../../domain/entities/hobbies_club_member_preview.dart';
import '../widgets/hobbies_club_capacity_bar.dart';
import '../widgets/hobbies_club_management_dialogs.dart';
import '../widgets/hobbies_club_privacy_badge.dart';

/// Presentation states for [HobbiesClubManagementScreen].
enum HobbiesClubManagementState {
  /// Management screen data is authorized and ready for presentation.
  ready,

  /// Club management context is actively loading.
  loading,

  /// Management service or club context is unavailable / integration pending.
  unavailable,

  /// Authorized empty response (club record missing / not found).
  empty,

  /// Recoverable error state with optional retry action.
  error,

  /// Access denied or unauthorized context (withholds all club and member data).
  accessDenied,
}

/// Standalone Hobbies Club Management UI Foundation (CF-06, CF-07, BRD v2.4-R1 §07.1).
///
/// Security & Business Invariants:
/// - [isTrustedManagementAuthorized] requires explicit `canManageClub == true`,
///   verified non-closed lifecycle (`isClosed == false`), and organizer/owner
///   standing (`HobbiesClubMembershipStatus.owner`); never infers authority
///   from role labels or unknown lifecycle states.
/// - Invalidates active confirmation modals and drops stale callbacks whenever
///   authorization, active Club ID, Hobbies identity, or target member state changes.
/// - Separates unavailable join-request statuses (`null`) from verified `pending`
///   requests and never fabricates pending counts or enables unverified approvals.
/// - Member role-change and removal controls fail closed when [currentHobbiesUserId]
///   (Hobbies-module identity), target role, or club-scoped membership verification
///   are missing.
class HobbiesClubManagementScreen extends StatefulWidget {
  final HobbiesClub? club;
  final HobbiesClubManagementState state;
  final String? errorMessage;
  final bool isAccessBlocked;
  final bool? canManageClub;

  /// Verified Hobbies-module profile/member identity (never account-level auth ID).
  final String? currentHobbiesUserId;

  final List<HobbiesClubMemberPreview>? members;
  final List<HobbiesClubJoinRequestPreview>? joinRequests;
  final bool isMembersLoading;
  final bool isJoinRequestsLoading;
  final bool? joinRequestNotificationsEnabled;
  final String? actionFeedbackMessage;
  final VoidCallback? onBackTap;
  final VoidCallback? onRetry;
  final VoidCallback? onViewPublicClubTap;
  final ValueChanged<HobbiesClubEditDraft>? onSaveClubInfo;
  final ValueChanged<List<String>>? onSaveRules;
  final ValueChanged<bool>? onPrivacyChangeRequested;
  final ValueChanged<bool>? onNotificationsToggleRequested;
  final ValueChanged<String>? onApproveJoinRequest;
  final ValueChanged<String>? onDeclineJoinRequest;
  final void Function(String userId, HobbiesClubMemberRole newRole)?
      onChangeMemberRole;
  final ValueChanged<String>? onRemoveMember;
  final VoidCallback? onCloseClubConfirmed;

  const HobbiesClubManagementScreen({
    super.key,
    this.club,
    this.state = HobbiesClubManagementState.ready,
    this.errorMessage,
    this.isAccessBlocked = false,
    this.canManageClub,
    this.currentHobbiesUserId,
    this.members,
    this.joinRequests,
    this.isMembersLoading = false,
    this.isJoinRequestsLoading = false,
    this.joinRequestNotificationsEnabled,
    this.actionFeedbackMessage,
    this.onBackTap,
    this.onRetry,
    this.onViewPublicClubTap,
    this.onSaveClubInfo,
    this.onSaveRules,
    this.onPrivacyChangeRequested,
    this.onNotificationsToggleRequested,
    this.onApproveJoinRequest,
    this.onDeclineJoinRequest,
    this.onChangeMemberRole,
    this.onRemoveMember,
    this.onCloseClubConfirmed,
  });

  /// Canonical fail-closed organizer management authorization check shared
  /// between routing guards and [HobbiesClubManagementScreen].
  static bool isTrustedManagementAuthorized({
    required HobbiesClub? club,
    required bool? canManageClub,
    String? expectedClubId,
  }) {
    if (club == null) return false;
    if (expectedClubId != null &&
        (expectedClubId.isEmpty || club.id != expectedClubId)) {
      return false;
    }
    if (canManageClub != true) return false;
    if (club.isClosed != false) return false;
    if (club.membershipStatus != HobbiesClubMembershipStatus.owner) {
      return false;
    }
    return true;
  }

  @override
  State<HobbiesClubManagementScreen> createState() =>
      _HobbiesClubManagementScreenState();
}

class _HobbiesClubManagementScreenState
    extends State<HobbiesClubManagementScreen> {
  final TextEditingController _memberSearchController = TextEditingController();
  String _memberSearchQuery = '';
  String _selectedRoleFilter = 'All';

  HobbiesClub? _activeClub;
  List<HobbiesClubMemberPreview>? _activeMembers;
  List<HobbiesClubJoinRequestPreview>? _activeJoinRequests;
  bool _hasOrganizerAuthority = false;

  int _authEpoch = 0;
  String? _activeClubId;
  String? _activeHobbiesUserId;
  _SafeModalAuthorizationNotifier? _activeModalValidNotifier;
  String? _activeModalTargetUserId;

  @override
  void initState() {
    super.initState();
    _syncAuthorizedState();
  }

  @override
  void didUpdateWidget(HobbiesClubManagementScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAuthorizedState();
  }

  @override
  void dispose() {
    _invalidateActiveConfirmations();
    _activeModalValidNotifier?.disposeSafely();
    _activeModalValidNotifier = null;
    _activeModalTargetUserId = null;
    _memberSearchController.dispose();
    super.dispose();
  }

  void _invalidateActiveConfirmations() {
    _authEpoch++;
    _activeModalValidNotifier?.revoke();
  }

  void _syncAuthorizedState() {
    final HobbiesClub? candidate = widget.club;
    final bool isAuthorized = !widget.isAccessBlocked &&
        widget.state == HobbiesClubManagementState.ready &&
        HobbiesClubManagementScreen.isTrustedManagementAuthorized(
          club: candidate,
          canManageClub: widget.canManageClub,
        );

    final bool clubIdentityChanged =
        _activeClubId != null && candidate?.id != _activeClubId;
    final bool hobbiesIdentityChanged = _activeHobbiesUserId != null &&
        widget.currentHobbiesUserId != _activeHobbiesUserId;

    if (!isAuthorized || candidate == null) {
      if (_hasOrganizerAuthority ||
          _activeClubId != null ||
          _activeModalValidNotifier != null) {
        _invalidateActiveConfirmations();
      }
      _activeClub = null;
      _activeMembers = null;
      _activeJoinRequests = null;
      _hasOrganizerAuthority = false;
      _activeClubId = null;
      _activeHobbiesUserId = null;
      return;
    }

    final List<HobbiesClubMemberPreview>? scopedMembers = widget.members != null
        ? List<HobbiesClubMemberPreview>.unmodifiable(
            widget.members!.where(
              (HobbiesClubMemberPreview m) =>
                  m.clubId == null || m.clubId == candidate.id,
            ),
          )
        : null;

    if (clubIdentityChanged || hobbiesIdentityChanged) {
      _invalidateActiveConfirmations();
    } else if (_activeModalTargetUserId != null) {
      final HobbiesClubMemberPreview? target = _findMemberById(
        scopedMembers,
        _activeModalTargetUserId!,
      );
      if (target == null ||
          !_isMemberActionAuthorized(candidate, target,
              isAuthorizedOverride: true)) {
        _invalidateActiveConfirmations();
      }
    }

    _activeClub = candidate;
    _activeClubId = candidate.id;
    _activeHobbiesUserId = widget.currentHobbiesUserId;
    _hasOrganizerAuthority = true;
    _activeMembers = scopedMembers;

    // Strict club-scoping: discard any join request belonging to another club ID.
    _activeJoinRequests = widget.joinRequests != null
        ? List<HobbiesClubJoinRequestPreview>.unmodifiable(
            widget.joinRequests!.where(
              (HobbiesClubJoinRequestPreview r) => r.clubId == candidate.id,
            ),
          )
        : null;
  }

  HobbiesClubMemberPreview? _findMemberById(
    List<HobbiesClubMemberPreview>? list,
    String userId,
  ) {
    if (list == null) return null;
    for (final HobbiesClubMemberPreview member in list) {
      if (member.userId == userId) {
        return member;
      }
    }
    return null;
  }

  bool _isMemberActionAuthorized(
    HobbiesClub club,
    HobbiesClubMemberPreview member, {
    bool? isAuthorizedOverride,
  }) {
    final bool authorized = isAuthorizedOverride ?? _hasOrganizerAuthority;
    if (!authorized) return false;
    final String? identity = widget.currentHobbiesUserId;
    if (identity == null || identity.trim().isEmpty) return false;
    if (member.role == null || member.role == HobbiesClubMemberRole.owner) {
      return false;
    }
    if (member.userId == identity) return false;
    if (member.clubId != club.id || member.isVerifiedMembership != true) {
      return false;
    }
    return true;
  }

  bool _canApproveJoinRequests(HobbiesClub club) {
    return _hasOrganizerAuthority &&
        club.hasCapacityData &&
        !club.isAdmissionProhibited &&
        club.isPrivate != null &&
        club.isPremiumExpired != null &&
        widget.onApproveJoinRequest != null;
  }

  bool _canDeclineJoinRequests() {
    return _hasOrganizerAuthority && widget.onDeclineJoinRequest != null;
  }

  void _handleApproveJoinRequest(
    HobbiesClub club,
    HobbiesClubJoinRequestPreview req,
  ) {
    final HobbiesClub? latestClub = widget.club;
    final ValueChanged<String>? freshCallback = widget.onApproveJoinRequest;
    if (widget.isAccessBlocked ||
        widget.state != HobbiesClubManagementState.ready ||
        !HobbiesClubManagementScreen.isTrustedManagementAuthorized(
          club: latestClub,
          canManageClub: widget.canManageClub,
          expectedClubId: club.id,
        ) ||
        latestClub == null ||
        !latestClub.hasCapacityData ||
        latestClub.isAdmissionProhibited ||
        latestClub.isPrivate == null ||
        latestClub.isPremiumExpired == null ||
        req.clubId != latestClub.id ||
        req.status != HobbiesClubJoinRequestStatus.pending ||
        freshCallback == null) {
      return;
    }
    freshCallback(req.requestId);
  }

  void _handleDeclineJoinRequest(
    HobbiesClub club,
    HobbiesClubJoinRequestPreview req,
  ) {
    final HobbiesClub? latestClub = widget.club;
    final ValueChanged<String>? freshCallback = widget.onDeclineJoinRequest;
    if (widget.isAccessBlocked ||
        widget.state != HobbiesClubManagementState.ready ||
        !HobbiesClubManagementScreen.isTrustedManagementAuthorized(
          club: latestClub,
          canManageClub: widget.canManageClub,
          expectedClubId: club.id,
        ) ||
        latestClub == null ||
        req.clubId != latestClub.id ||
        req.status != HobbiesClubJoinRequestStatus.pending ||
        freshCallback == null) {
      return;
    }
    freshCallback(req.requestId);
  }

  Future<void> _openGuardedConfirmation<T>({
    required HobbiesClub club,
    required Future<T?> Function(ValueListenable<bool> authorizedListenable)
        openModal,
    required void Function(T result) emitFresh,
    HobbiesClubMemberPreview? targetMember,
    bool Function(HobbiesClub latestClub)? operationPredicate,
  }) async {
    if (!_hasOrganizerAuthority ||
        _activeClub == null ||
        _activeClub!.id != club.id) {
      return;
    }
    if (targetMember != null &&
        !_isMemberActionAuthorized(club, targetMember)) {
      return;
    }
    if (operationPredicate != null && !operationPredicate(club)) {
      return;
    }

    final _SafeModalAuthorizationNotifier modalGuard =
        _SafeModalAuthorizationNotifier();
    _activeModalValidNotifier = modalGuard;
    _activeModalTargetUserId = targetMember?.userId;
    final int capturedEpoch = _authEpoch;
    final String capturedClubId = club.id;
    final String? capturedHobbiesUserId = widget.currentHobbiesUserId;

    try {
      final T? result = await openModal(modalGuard);
      if (!mounted ||
          _authEpoch != capturedEpoch ||
          !modalGuard.value ||
          widget.isAccessBlocked ||
          widget.state != HobbiesClubManagementState.ready) {
        return;
      }

      final HobbiesClub? latestClub = widget.club;
      if (!HobbiesClubManagementScreen.isTrustedManagementAuthorized(
            club: latestClub,
            canManageClub: widget.canManageClub,
            expectedClubId: capturedClubId,
          ) ||
          latestClub == null) {
        return;
      }

      if (widget.currentHobbiesUserId != capturedHobbiesUserId) {
        return;
      }

      if (operationPredicate != null && !operationPredicate(latestClub)) {
        return;
      }

      if (targetMember != null) {
        final HobbiesClubMemberPreview? latestMember =
            _findMemberById(_activeMembers, targetMember.userId);
        if (latestMember == null ||
            !_isMemberActionAuthorized(latestClub, latestMember)) {
          return;
        }
      }

      if (result != null) {
        emitFresh(result);
      }
    } finally {
      if (identical(_activeModalValidNotifier, modalGuard)) {
        _activeModalValidNotifier = null;
        _activeModalTargetUserId = null;
      }
      modalGuard.disposeSafely();
    }
  }

  Future<void> _handleEditInfo(HobbiesClub club) async {
    if (widget.onSaveClubInfo == null) return;
    await _openGuardedConfirmation<HobbiesClubEditDraft>(
      club: club,
      openModal: (ValueListenable<bool> guard) =>
          HobbiesClubManagementDialogs.showEditInfoDialog(
        context,
        club: club,
        authorizedListenable: guard,
      ),
      emitFresh: (HobbiesClubEditDraft draft) {
        widget.onSaveClubInfo?.call(draft);
      },
    );
  }

  Future<void> _handleEditRules(HobbiesClub club) async {
    if (widget.onSaveRules == null) return;
    await _openGuardedConfirmation<List<String>>(
      club: club,
      openModal: (ValueListenable<bool> guard) =>
          HobbiesClubManagementDialogs.showRulesEditorDialog(
        context,
        initialRules: club.rules,
        authorizedListenable: guard,
      ),
      emitFresh: (List<String> updatedRules) {
        widget.onSaveRules?.call(updatedRules);
      },
    );
  }

  Future<void> _handlePrivacyToggle(HobbiesClub club, bool nextPrivate) async {
    if (widget.onPrivacyChangeRequested == null || club.isPrivate == null) {
      return;
    }
    await _openGuardedConfirmation<bool>(
      club: club,
      operationPredicate: (HobbiesClub latestClub) =>
          latestClub.isPrivate != null,
      openModal: (ValueListenable<bool> guard) =>
          HobbiesClubManagementDialogs.showPrivacyConfirmDialog(
        context,
        clubName: club.name,
        targetPrivate: nextPrivate,
        authorizedListenable: guard,
      ),
      emitFresh: (bool confirmed) {
        if (confirmed) {
          widget.onPrivacyChangeRequested?.call(nextPrivate);
        }
      },
    );
  }

  Future<void> _handleChangeRole(
    HobbiesClub club,
    HobbiesClubMemberPreview member,
  ) async {
    if (widget.onChangeMemberRole == null) return;
    await _openGuardedConfirmation<HobbiesClubMemberRole>(
      club: club,
      targetMember: member,
      openModal: (ValueListenable<bool> guard) =>
          HobbiesClubManagementDialogs.showRoleChangeSheet(
        context,
        member: member,
        authorizedListenable: guard,
      ),
      emitFresh: (HobbiesClubMemberRole selectedRole) {
        widget.onChangeMemberRole?.call(member.userId, selectedRole);
      },
    );
  }

  Future<void> _handleRemoveMember(
    HobbiesClub club,
    HobbiesClubMemberPreview member,
  ) async {
    if (widget.onRemoveMember == null) return;
    await _openGuardedConfirmation<bool>(
      club: club,
      targetMember: member,
      openModal: (ValueListenable<bool> guard) =>
          HobbiesClubManagementDialogs.showRemoveMemberDialog(
        context,
        member: member,
        clubName: club.name,
        authorizedListenable: guard,
      ),
      emitFresh: (bool confirmed) {
        if (confirmed) {
          widget.onRemoveMember?.call(member.userId);
        }
      },
    );
  }

  Future<void> _handleClosure(HobbiesClub club) async {
    if (widget.onCloseClubConfirmed == null) return;
    await _openGuardedConfirmation<bool>(
      club: club,
      operationPredicate: (HobbiesClub latestClub) =>
          latestClub.membershipStatus == HobbiesClubMembershipStatus.owner &&
          latestClub.isClosed == false,
      openModal: (ValueListenable<bool> guard) =>
          HobbiesClubManagementDialogs.showTwoStepClosureFlow(
        context,
        club: club,
        authorizedListenable: guard,
      ),
      emitFresh: (bool confirmed) {
        if (confirmed) {
          widget.onCloseClubConfirmed?.call();
        }
      },
    );
  }

  String _sanitizeErrorMessage(String? raw) {
    final String trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Unable to load club management details.';
    }
    final String lower = trimmed.toLowerCase();
    if (lower.contains('exception:') ||
        lower.contains('stacktrace') ||
        lower.contains('bearer ') ||
        lower.contains('http://') ||
        lower.contains('https://')) {
      return 'Unable to load club management details.';
    }
    return trimmed;
  }

  @override
  Widget build(BuildContext context) {
    return AndrilHobbiesScaffold(
      body: Column(
        children: <Widget>[
          _buildTopBar(context),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: Color(0xFFE2E8F0))),
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: 'Back from Club Management',
            child: IconButton(
              key: const Key('hobbies_club_manage_back_button'),
              icon: const Icon(
                Icons.arrow_back_rounded,
                color: HobbiesTheme.textDark,
              ),
              tooltip: 'Back',
              onPressed:
                  widget.onBackTap ?? () => Navigator.of(context).maybePop(),
            ),
          ),
          const SizedBox(width: 4.0),
          Expanded(
            child: Text(
              _hasOrganizerAuthority ? 'Manage Club' : 'Club Management',
              style: const TextStyle(
                fontSize: 18.0,
                fontWeight: FontWeight.w800,
                color: HobbiesTheme.textDark,
                letterSpacing: -0.3,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (_hasOrganizerAuthority)
            IconButton(
              key: const Key('hobbies_club_manage_view_public_button'),
              icon: const Icon(
                Icons.visibility_outlined,
                color: Color(0xFF064E3B),
              ),
              tooltip: 'View Public Club',
              onPressed: widget.onViewPublicClubTap,
            ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (widget.isAccessBlocked ||
        widget.state == HobbiesClubManagementState.accessDenied) {
      return _buildAccessDeniedState();
    }

    switch (widget.state) {
      case HobbiesClubManagementState.loading:
        return _buildLoadingSkeleton();
      case HobbiesClubManagementState.unavailable:
        return _buildUnavailableState();
      case HobbiesClubManagementState.empty:
        return _buildEmptyState();
      case HobbiesClubManagementState.error:
        return _buildErrorState();
      case HobbiesClubManagementState.accessDenied:
        return _buildAccessDeniedState();
      case HobbiesClubManagementState.ready:
        if (widget.club == null) {
          return _buildUnavailableState();
        }
        if (!_hasOrganizerAuthority || _activeClub == null) {
          return _buildAccessDeniedState();
        }
        return _buildManagementContent(_activeClub!);
    }
  }

  Widget _buildManagementContent(HobbiesClub club) {
    final bool isOwner =
        club.membershipStatus == HobbiesClubMembershipStatus.owner;

    return SingleChildScrollView(
      key: const Key('hobbies_club_manage_scroll_view'),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 28.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (widget.actionFeedbackMessage != null &&
              widget.actionFeedbackMessage!.trim().isNotEmpty) ...[
            Container(
              key: const Key('hobbies_club_manage_feedback_banner'),
              width: double.infinity,
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: const Color(0xFFE6FAF4),
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: const Color(0xFFA7F3D0)),
              ),
              child: Text(
                widget.actionFeedbackMessage!,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF064E3B),
                ),
              ),
            ),
            const SizedBox(height: 14.0),
          ],
          _buildOverviewCard(club),
          const SizedBox(height: 14.0),
          _buildJoinRequestsSection(club),
          const SizedBox(height: 14.0),
          _buildConfigurationSection(club),
          const SizedBox(height: 14.0),
          _buildMembersSection(club),
          if (isOwner) ...[
            const SizedBox(height: 14.0),
            _buildDangerZone(club),
          ],
        ],
      ),
    );
  }

  Widget _buildOverviewCard(HobbiesClub club) {
    return Container(
      key: const Key('hobbies_club_manage_overview_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: _sectionCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 8.0,
            runSpacing: 6.0,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9.0,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFF064E3B),
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: Text(
                  club.category,
                  style: const TextStyle(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
              ),
              HobbiesClubPrivacyBadge(isPrivate: club.isPrivate),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8.0,
                  vertical: 4.0,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(8.0),
                ),
                child: const Text(
                  'Organizer View',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1D4ED8),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12.0),
          Text(
            club.name,
            style: const TextStyle(
              fontSize: 18.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 6.0),
          Text(
            club.description,
            style: const TextStyle(
              fontSize: 12.5,
              color: HobbiesTheme.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14.0),
          HobbiesClubCapacityBar(club: club),
          const SizedBox(height: 8.0),
          Text(
            club.isPremiumExpiredBlocked
                ? 'Premium expired: existing members are retained, while new admissions remain paused at or above 50 members.'
                : 'Free tier limit: 50 members • Premium tier limit: 100 members. All roles count toward capacity.',
            style: TextStyle(
              fontSize: 11.5,
              color: club.isPremiumExpiredBlocked
                  ? HobbiesTheme.errorColor
                  : HobbiesTheme.textSecondary,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildJoinRequestsSection(HobbiesClub club) {
    final List<HobbiesClubJoinRequestPreview>? requests = _activeJoinRequests;
    final List<HobbiesClubJoinRequestPreview> verifiedPendingRequests =
        requests == null
            ? const <HobbiesClubJoinRequestPreview>[]
            : requests
                .where(
                  (HobbiesClubJoinRequestPreview r) =>
                      r.status == HobbiesClubJoinRequestStatus.pending,
                )
                .toList();
    final List<HobbiesClubJoinRequestPreview> unavailableStatusRequests =
        requests == null
            ? const <HobbiesClubJoinRequestPreview>[]
            : requests
                .where((HobbiesClubJoinRequestPreview r) => r.status == null)
                .toList();

    final String? badgeLabel;
    if (widget.isJoinRequestsLoading || requests == null) {
      badgeLabel = null;
    } else if (unavailableStatusRequests.isNotEmpty &&
        verifiedPendingRequests.isEmpty) {
      badgeLabel = 'Status Unavailable';
    } else if (unavailableStatusRequests.isNotEmpty) {
      badgeLabel = '${verifiedPendingRequests.length} Verified Pending';
    } else {
      badgeLabel = '${verifiedPendingRequests.length} Pending';
    }

    return Container(
      key: const Key('hobbies_club_manage_join_requests_section'),
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: _sectionCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.person_add_alt_1_outlined,
                size: 18.0,
                color: Color(0xFF064E3B),
              ),
              const SizedBox(width: 8.0),
              const Expanded(
                child: Text(
                  'Join Requests',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: HobbiesTheme.textDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (badgeLabel != null)
                Container(
                  key: const Key('hobbies_club_manage_requests_count_badge'),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8.0,
                    vertical: 3.0,
                  ),
                  decoration: BoxDecoration(
                    color: verifiedPendingRequests.isNotEmpty
                        ? const Color(0xFFFEF3C7)
                        : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8.0),
                  ),
                  child: Text(
                    badgeLabel,
                    style: TextStyle(
                      fontSize: 11.0,
                      fontWeight: FontWeight.w700,
                      color: verifiedPendingRequests.isNotEmpty
                          ? const Color(0xFF92400E)
                          : const Color(0xFF475569),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10.0),
          if (widget.isJoinRequestsLoading)
            const Padding(
              key: Key('hobbies_club_manage_requests_loading'),
              padding: EdgeInsets.symmetric(vertical: 12.0),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.0,
                  color: Color(0xFF064E3B),
                ),
              ),
            )
          else if (requests == null)
            const Text(
              'Join requests are unavailable right now.',
              key: Key('hobbies_club_manage_requests_unavailable'),
              style: TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
              ),
            )
          else if (verifiedPendingRequests.isEmpty &&
              unavailableStatusRequests.isEmpty)
            const Text(
              'No pending join requests.',
              key: Key('hobbies_club_manage_requests_empty'),
              style: TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
              ),
            )
          else ...[
            if (unavailableStatusRequests.isNotEmpty) ...[
              Container(
                key: const Key(
                  'hobbies_club_manage_requests_status_unavailable_notice',
                ),
                width: double.infinity,
                padding: const EdgeInsets.all(10.0),
                margin: const EdgeInsets.only(bottom: 10.0),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                child: Text(
                  '${unavailableStatusRequests.length} join request record(s) have unavailable review status and cannot be actioned.',
                  style: const TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ],
            if (verifiedPendingRequests.isNotEmpty &&
                (club.isAdmissionProhibited ||
                    !club.hasCapacityData ||
                    club.isPrivate == null ||
                    club.isPremiumExpired == null)) ...[
              Container(
                key: const Key('hobbies_club_manage_admission_paused_notice'),
                width: double.infinity,
                padding: const EdgeInsets.all(10.0),
                margin: const EdgeInsets.only(bottom: 10.0),
                decoration: BoxDecoration(
                  color: const Color(0xFFFFFBEB),
                  borderRadius: BorderRadius.circular(10.0),
                  border: Border.all(color: const Color(0xFFFDE68A)),
                ),
                child: Text(
                  club.isAdmissionProhibited
                      ? 'Approvals paused: Club capacity or Free tier limit reached.'
                      : 'Approvals paused: Verified capacity or lifecycle status is unavailable.',
                  style: const TextStyle(
                    fontSize: 12.0,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF92400E),
                  ),
                ),
              ),
            ],
            ...verifiedPendingRequests.map(
              (HobbiesClubJoinRequestPreview req) =>
                  _buildJoinRequestCard(club, req),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildJoinRequestCard(
    HobbiesClub club,
    HobbiesClubJoinRequestPreview req,
  ) {
    final bool canApprove = _canApproveJoinRequests(club);
    final bool canDecline = _canDeclineJoinRequests();

    return Container(
      key: Key('hobbies_club_manage_request_${req.requestId}'),
      margin: const EdgeInsets.only(bottom: 10.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 18.0,
                backgroundColor: const Color(0xFFE6FAF4),
                child: Text(
                  req.displayName.trim().isNotEmpty
                      ? req.displayName.trim().substring(0, 1).toUpperCase()
                      : '?',
                  style: const TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF064E3B),
                  ),
                ),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      req.displayName,
                      style: const TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: HobbiesTheme.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      <String>[
                        if (req.primaryHobby != null &&
                            req.primaryHobby!.trim().isNotEmpty)
                          req.primaryHobby!,
                        if (req.requestedAt != null &&
                            req.requestedAt!.trim().isNotEmpty)
                          req.requestedAt!,
                      ].join(' • '),
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: HobbiesTheme.textSecondary,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (req.message != null && req.message!.trim().isNotEmpty) ...[
            const SizedBox(height: 8.0),
            Text(
              '"${req.message!}"',
              style: const TextStyle(
                fontSize: 12.0,
                fontStyle: FontStyle.italic,
                color: HobbiesTheme.textDark,
              ),
            ),
          ],
          const SizedBox(height: 10.0),
          LayoutBuilder(
            builder: (BuildContext ctx, BoxConstraints constraints) {
              final bool stack = constraints.maxWidth < 260.0;
              final Widget declineBtn = SizedBox(
                height: 44.0,
                child: OutlinedButton(
                  key: Key('hobbies_club_manage_decline_${req.requestId}'),
                  onPressed: canDecline
                      ? () => _handleDeclineJoinRequest(club, req)
                      : null,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HobbiesTheme.textSecondary,
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                  ),
                  child: const Text(
                    'Decline',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              );
              final Widget approveBtn = SizedBox(
                height: 44.0,
                child: ElevatedButton(
                  key: Key('hobbies_club_manage_approve_${req.requestId}'),
                  onPressed: canApprove
                      ? () => _handleApproveJoinRequest(club, req)
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF064E3B),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFFE2E8F0),
                    disabledForegroundColor: const Color(0xFF94A3B8),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                  ),
                  child: const Text(
                    'Approve',
                    style: TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              );

              if (stack) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    approveBtn,
                    const SizedBox(height: 8.0),
                    declineBtn,
                  ],
                );
              }
              return Row(
                children: <Widget>[
                  Expanded(child: declineBtn),
                  const SizedBox(width: 8.0),
                  Expanded(child: approveBtn),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildConfigurationSection(HobbiesClub club) {
    final bool? isPrivate = club.isPrivate;
    final bool? notificationsEnabled = widget.joinRequestNotificationsEnabled;

    return SizedBox(
      width: double.infinity,
      child: Material(
        key: const Key('hobbies_club_manage_config_section'),
        color: Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16.0),
          side: const BorderSide(color: Color(0xFFE2E8F0)),
        ),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  const Icon(
                    Icons.tune_rounded,
                    size: 18.0,
                    color: Color(0xFF064E3B),
                  ),
                  const SizedBox(width: 8.0),
                  const Expanded(
                    child: Text(
                      'Configuration & Guidelines',
                      style: TextStyle(
                        fontSize: 15.0,
                        fontWeight: FontWeight.w700,
                        color: HobbiesTheme.textDark,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    key: const Key('hobbies_club_manage_edit_info_button'),
                    onPressed: widget.onSaveClubInfo != null
                        ? () => _handleEditInfo(club)
                        : null,
                    child: const Text(
                      'Edit Info',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6.0),
              if (club.tags.isNotEmpty) ...[
                Wrap(
                  spacing: 6.0,
                  runSpacing: 6.0,
                  children: club.tags
                      .map(
                        (String tag) => Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8.0,
                            vertical: 3.0,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE6FAF4),
                            borderRadius: BorderRadius.circular(8.0),
                          ),
                          child: Text(
                            '#$tag',
                            style: const TextStyle(
                              fontSize: 11.0,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF064E3B),
                            ),
                          ),
                        ),
                      )
                      .toList(),
                ),
                const SizedBox(height: 10.0),
              ],

              // Privacy Mode Switch
              SwitchListTile.adaptive(
                key: const Key('hobbies_club_manage_privacy_switch'),
                value: isPrivate ?? false,
                onChanged: (widget.onPrivacyChangeRequested != null &&
                        isPrivate != null)
                    ? (bool next) => _handlePrivacyToggle(club, next)
                    : null,
                activeTrackColor: const Color(0xFF064E3B),
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Private Club Mode',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: HobbiesTheme.textDark,
                  ),
                ),
                subtitle: Text(
                  isPrivate == null
                      ? 'Privacy setting unavailable'
                      : (isPrivate
                          ? 'New applicants require organizer approval'
                          : 'Eligible members may join directly'),
                  style: const TextStyle(
                    fontSize: 12.0,
                    color: HobbiesTheme.textSecondary,
                  ),
                ),
              ),

              // Join Request Notification Alerts Switch
              SwitchListTile.adaptive(
                key: const Key('hobbies_club_manage_notifications_switch'),
                value: notificationsEnabled ?? false,
                onChanged: (widget.onNotificationsToggleRequested != null &&
                        notificationsEnabled != null)
                    ? widget.onNotificationsToggleRequested
                    : null,
                activeTrackColor: const Color(0xFF064E3B),
                contentPadding: EdgeInsets.zero,
                title: const Text(
                  'Join Request Alerts',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: HobbiesTheme.textDark,
                  ),
                ),
                subtitle: Text(
                  notificationsEnabled == null
                      ? 'Notification preference unavailable'
                      : (notificationsEnabled
                          ? 'Organizer notifications active'
                          : 'Organizer notifications muted'),
                  style: const TextStyle(
                    fontSize: 12.0,
                    color: HobbiesTheme.textSecondary,
                  ),
                ),
              ),

              const Divider(height: 20.0, color: Color(0xFFE2E8F0)),
              Row(
                children: <Widget>[
                  const Expanded(
                    child: Text(
                      'Published Community Rules',
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                        color: HobbiesTheme.textDark,
                      ),
                    ),
                  ),
                  TextButton(
                    key: const Key('hobbies_club_manage_edit_rules_button'),
                    onPressed: widget.onSaveRules != null
                        ? () => _handleEditRules(club)
                        : null,
                    child: const Text(
                      'Edit Rules',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6.0),
              if (club.rules.isEmpty)
                const Text(
                  'No community rules published yet.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: HobbiesTheme.textSecondary,
                  ),
                )
              else
                ...club.rules.asMap().entries.map(
                      (MapEntry<int, String> entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 6.0),
                        child: Text(
                          '${entry.key + 1}. ${entry.value}',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: HobbiesTheme.textDark,
                            height: 1.35,
                          ),
                        ),
                      ),
                    ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMembersSection(HobbiesClub club) {
    final List<HobbiesClubMemberPreview>? members = _activeMembers;
    final String heading = club.memberCount != null
        ? 'Member Management (${club.memberCount})'
        : 'Member Management (Count Unavailable)';

    final String query = _memberSearchQuery.trim().toLowerCase();
    final List<HobbiesClubMemberPreview> filteredMembers = members == null
        ? const <HobbiesClubMemberPreview>[]
        : members.where((HobbiesClubMemberPreview m) {
            final bool matchesQuery = query.isEmpty ||
                m.displayName.toLowerCase().contains(query) ||
                (m.primaryHobby?.toLowerCase().contains(query) ?? false);
            if (!matchesQuery) return false;

            switch (_selectedRoleFilter) {
              case 'Organizers':
                return m.role == HobbiesClubMemberRole.owner ||
                    m.role == HobbiesClubMemberRole.admin;
              case 'Moderators':
                return m.role == HobbiesClubMemberRole.moderator;
              case 'Members':
                return m.role == HobbiesClubMemberRole.member;
              default:
                return true;
            }
          }).toList();

    return Container(
      key: const Key('hobbies_club_manage_members_section'),
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: _sectionCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: double.infinity,
            child: Wrap(
              spacing: 8.0,
              runSpacing: 6.0,
              crossAxisAlignment: WrapCrossAlignment.center,
              alignment: WrapAlignment.spaceBetween,
              children: <Widget>[
                Text(
                  heading,
                  style: const TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: HobbiesTheme.textDark,
                  ),
                ),
                TextButton.icon(
                  key: const Key('hobbies_club_manage_roles_matrix_button'),
                  onPressed: () {
                    final _SafeModalAuthorizationNotifier matrixGuard =
                        _SafeModalAuthorizationNotifier();
                    _activeModalValidNotifier = matrixGuard;
                    HobbiesClubManagementDialogs.showRolesPermissionsSheet(
                      context,
                      authorizedListenable: matrixGuard,
                    ).whenComplete(() {
                      if (identical(_activeModalValidNotifier, matrixGuard)) {
                        _activeModalValidNotifier = null;
                      }
                      matrixGuard.disposeSafely();
                    });
                  },
                  icon: const Icon(Icons.info_outline_rounded, size: 16.0),
                  label: const Text(
                    'Roles Matrix',
                    style:
                        TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10.0),
          if (widget.isMembersLoading)
            const Padding(
              key: Key('hobbies_club_manage_members_loading'),
              padding: EdgeInsets.symmetric(vertical: 12.0),
              child: Center(
                child: CircularProgressIndicator(
                  strokeWidth: 2.0,
                  color: Color(0xFF064E3B),
                ),
              ),
            )
          else if (members == null)
            const Text(
              'The member list is unavailable right now.',
              key: Key('hobbies_club_manage_members_unavailable'),
              style: TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
              ),
            )
          else if (members.isEmpty)
            const Text(
              'No member records returned.',
              key: Key('hobbies_club_manage_members_empty'),
              style: TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
              ),
            )
          else ...[
            TextField(
              key: const Key('hobbies_club_manage_member_search_input'),
              controller: _memberSearchController,
              onChanged: (String value) {
                setState(() => _memberSearchQuery = value);
              },
              decoration: InputDecoration(
                hintText: 'Search members by name or hobby...',
                prefixIcon: const Icon(Icons.search_rounded, size: 18.0),
                filled: true,
                fillColor: const Color(0xFFF8FAFC),
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: 12.0,
                  vertical: 10.0,
                ),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10.0),
                  borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                ),
              ),
            ),
            const SizedBox(height: 8.0),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: <String>[
                  'All',
                  'Organizers',
                  'Moderators',
                  'Members',
                ].map((String label) {
                  final bool isSelected = _selectedRoleFilter == label;
                  return Padding(
                    padding: const EdgeInsets.only(right: 6.0),
                    child: ChoiceChip(
                      key: Key(
                        'hobbies_club_manage_member_filter_${label.toLowerCase()}',
                      ),
                      label: Text(label),
                      selected: isSelected,
                      onSelected: (bool selected) {
                        if (selected) {
                          setState(() => _selectedRoleFilter = label);
                        }
                      },
                      selectedColor: const Color(0xFF064E3B),
                      labelStyle: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color:
                            isSelected ? Colors.white : HobbiesTheme.textDark,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 10.0),
            if (filteredMembers.isEmpty)
              const Padding(
                key: Key('hobbies_club_manage_members_filtered_empty'),
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: Text(
                  'No members match your search or role filter.',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: HobbiesTheme.textSecondary,
                  ),
                ),
              )
            else
              ...filteredMembers.map(
                (HobbiesClubMemberPreview member) =>
                    _buildMemberRow(club, member),
              ),
          ],
        ],
      ),
    );
  }

  Widget _buildMemberRow(HobbiesClub club, HobbiesClubMemberPreview member) {
    final bool isProtectedOwner = member.role == HobbiesClubMemberRole.owner;
    final bool isSelf = widget.currentHobbiesUserId != null &&
        widget.currentHobbiesUserId!.trim().isNotEmpty &&
        member.userId == widget.currentHobbiesUserId;
    final bool showControls = !isProtectedOwner && !isSelf;

    final bool canMutateMember = _isMemberActionAuthorized(club, member);
    final bool canChangeRole =
        canMutateMember && widget.onChangeMemberRole != null;
    final bool canRemove = canMutateMember && widget.onRemoveMember != null;

    return Container(
      key: Key('hobbies_club_manage_member_${member.userId}'),
      margin: const EdgeInsets.only(bottom: 10.0),
      padding: const EdgeInsets.all(12.0),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12.0),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              CircleAvatar(
                radius: 18.0,
                backgroundColor: const Color(0xFFE6FAF4),
                child: Text(
                  member.displayName.trim().isNotEmpty
                      ? member.displayName.trim().substring(0, 1).toUpperCase()
                      : '?',
                  style: const TextStyle(
                    fontSize: 13.0,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF064E3B),
                  ),
                ),
              ),
              const SizedBox(width: 10.0),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 6.0,
                      runSpacing: 4.0,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          member.displayName,
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: HobbiesTheme.textDark,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6.0,
                            vertical: 2.0,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFE6FAF4),
                            borderRadius: BorderRadius.circular(6.0),
                          ),
                          child: Text(
                            member.role?.label ?? 'Role Unavailable',
                            style: const TextStyle(
                              fontSize: 10.0,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF064E3B),
                            ),
                          ),
                        ),
                      ],
                    ),
                    if (member.primaryHobby != null &&
                        member.primaryHobby!.trim().isNotEmpty)
                      Text(
                        member.primaryHobby!,
                        style: const TextStyle(
                          fontSize: 11.5,
                          color: HobbiesTheme.textSecondary,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          if (showControls) ...[
            const SizedBox(height: 10.0),
            Wrap(
              spacing: 8.0,
              runSpacing: 8.0,
              children: <Widget>[
                OutlinedButton.icon(
                  key: Key('hobbies_club_manage_member_role_${member.userId}'),
                  onPressed: canChangeRole
                      ? () => _handleChangeRole(club, member)
                      : null,
                  icon: const Icon(Icons.swap_horiz_rounded, size: 16.0),
                  label: const Text(
                    'Change Role',
                    style:
                        TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF064E3B),
                    minimumSize: const Size(0.0, 44.0),
                    side: BorderSide(
                      color: canChangeRole
                          ? const Color(0xFF064E3B)
                          : const Color(0xFFE2E8F0),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  key:
                      Key('hobbies_club_manage_member_remove_${member.userId}'),
                  onPressed: canRemove
                      ? () => _handleRemoveMember(club, member)
                      : null,
                  icon: const Icon(Icons.person_remove_rounded, size: 16.0),
                  label: const Text(
                    'Remove',
                    style:
                        TextStyle(fontSize: 12.0, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: HobbiesTheme.errorColor,
                    minimumSize: const Size(0.0, 44.0),
                    side: BorderSide(
                      color: canRemove
                          ? HobbiesTheme.errorColor
                          : const Color(0xFFE2E8F0),
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10.0),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildDangerZone(HobbiesClub club) {
    return Container(
      key: const Key('hobbies_club_manage_danger_zone'),
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF2F2),
        borderRadius: BorderRadius.circular(16.0),
        border: Border.all(color: const Color(0xFFFECACA)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Icon(
                Icons.warning_amber_rounded,
                color: HobbiesTheme.errorColor,
                size: 20.0,
              ),
              SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  'Danger Zone',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w800,
                    color: HobbiesTheme.errorColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          const Text(
            'Permanently close and archive this club. Existing discussions become read-only and active memberships conclude.',
            style: TextStyle(
              fontSize: 12.5,
              color: Color(0xFF991B1B),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 14.0),
          Semantics(
            button: true,
            enabled: widget.onCloseClubConfirmed != null,
            label: 'Close and Archive Club',
            child: SizedBox(
              width: double.infinity,
              height: 46.0,
              child: ElevatedButton.icon(
                key: const Key('hobbies_club_manage_close_club_button'),
                onPressed: widget.onCloseClubConfirmed != null
                    ? () => _handleClosure(club)
                    : null,
                icon: const Icon(Icons.delete_forever_rounded, size: 18.0),
                label: const Text(
                  'Close & Archive Club',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: HobbiesTheme.errorColor,
                  foregroundColor: Colors.white,
                  disabledBackgroundColor: const Color(0xFFFECACA),
                  disabledForegroundColor: Colors.white70,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12.0),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUnavailableState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_club_manage_unavailable_state'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 64.0,
            height: 64.0,
            decoration: const BoxDecoration(
              color: Color(0xFFD2F2E0),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.admin_panel_settings_outlined,
              color: Color(0xFF16803D),
              size: 32.0,
            ),
          ),
          const SizedBox(height: 16.0),
          const Text(
            'Club management is unavailable',
            style: TextStyle(
              fontSize: 17.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6.0),
          const Text(
            'Organizer tools will appear when club management is ready.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13.0,
              color: HobbiesTheme.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_club_manage_empty_state'),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.search_off_rounded,
            size: 44.0,
            color: HobbiesTheme.textSecondary,
          ),
          SizedBox(height: 12.0),
          Text(
            'Club Not Found',
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 6.0),
          Text(
            'This club record is unavailable or cannot be managed.',
            style: TextStyle(fontSize: 13.0, color: HobbiesTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return SingleChildScrollView(
      key: const Key('hobbies_club_manage_loading_skeleton'),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        children: <Widget>[
          Container(
            height: 120.0,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(16.0),
            ),
          ),
          const SizedBox(height: 14.0),
          Container(
            height: 110.0,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
          ),
          const SizedBox(height: 14.0),
          Container(
            height: 140.0,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_club_manage_error_banner'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(
            Icons.error_outline_rounded,
            color: HobbiesTheme.errorColor,
            size: 40.0,
          ),
          const SizedBox(height: 12.0),
          Text(
            _sanitizeErrorMessage(widget.errorMessage),
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
          ),
          if (widget.onRetry != null) ...[
            const SizedBox(height: 12.0),
            OutlinedButton(
              key: const Key('hobbies_club_manage_retry_button'),
              onPressed: widget.onRetry,
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFF064E3B),
                side: const BorderSide(color: Color(0xFF064E3B)),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10.0),
                ),
              ),
              child: const Text('Try Again'),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAccessDeniedState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_club_manage_access_denied'),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.lock_outline_rounded,
            size: 48.0,
            color: Color(0xFF475569),
          ),
          SizedBox(height: 12.0),
          Text(
            'Organizer Access Restricted',
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 6.0),
          Text(
            'Club management controls are restricted to authorized club organizers.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildScrollablePlaceholder({
    required Widget child,
    Key? key,
  }) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SingleChildScrollView(
          key: key,
          physics: const AlwaysScrollableScrollPhysics(
            parent: BouncingScrollPhysics(),
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: child,
              ),
            ),
          ),
        );
      },
    );
  }

  BoxDecoration _sectionCardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16.0),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    );
  }
}

/// Decouples synchronous modal revocation from Flutter widget listener
/// notifications and defers disposal until active modal gates detach.
class _SafeModalAuthorizationNotifier extends ChangeNotifier
    implements ValueListenable<bool> {
  bool _isAuthorized = true;
  bool _pendingDispose = false;
  bool _disposed = false;
  bool _notifyScheduled = false;

  @override
  bool get value => _isAuthorized;

  void revoke() {
    if (!_isAuthorized || _disposed) return;
    _isAuthorized = false;
    if (_notifyScheduled) return;
    _notifyScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _notifyScheduled = false;
      if (_disposed) return;
      notifyListeners();
    });
  }

  @override
  void removeListener(VoidCallback listener) {
    if (_disposed) return;
    super.removeListener(listener);
    if (_pendingDispose && !hasListeners) {
      _disposed = true;
      super.dispose();
    }
  }

  void disposeSafely() {
    if (_disposed) return;
    _isAuthorized = false;
    if (!hasListeners) {
      _disposed = true;
      super.dispose();
    } else {
      _pendingDispose = true;
    }
  }
}
