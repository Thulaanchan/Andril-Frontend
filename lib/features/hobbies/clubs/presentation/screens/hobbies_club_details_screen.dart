import 'package:flutter/material.dart';

import 'package:andril_mobile/app/themes/hobbies/hobbies_theme.dart';
import 'package:andril_mobile/features/hobbies/presentation/widgets/andril_hobbies_scaffold.dart';
import '../../domain/entities/hobbies_club.dart';
import '../../domain/entities/hobbies_club_member_preview.dart';
import '../widgets/hobbies_club_capacity_bar.dart';
import '../widgets/hobbies_club_membership_badge.dart';
import '../widgets/hobbies_club_privacy_badge.dart';

/// Presentation states for [HobbiesClubDetailsScreen].
enum HobbiesClubDetailsState {
  /// Club record is authorized and ready for presentation.
  ready,

  /// Club details are actively loading.
  loading,

  /// Service or contract integration is pending / data is unavailable.
  unavailable,

  /// Authorized empty response (club record missing / not found).
  empty,

  /// Recoverable error state with optional retry action.
  error,

  /// Access denied or blocked club state (withholds all club details).
  accessDenied,
}

/// Standalone Hobbies Club Details and Membership UI Foundation (CF-06, CF-07, BRD v2.4-R1 §07.1).
///
/// Features:
/// - Displays verified club identity, category, privacy, location, and creation year.
/// - Reuses official Hobbies theme tokens, [AndrilHobbiesScaffold], capacity bar, and badges.
/// - Gates member roster details and discussion previews behind active membership standing.
/// - Withholds restricted details for unauthorized, closed, or blocked clubs.
/// - Keeps live membership, moderation, messaging, and management operations disabled
///   unless explicit trusted callbacks are injected.
/// - Supports reactive state updates and immediate content purging when authorization is revoked.
/// - Responsive and overflow-free across 320x568dp, 390x844dp, and 412x915dp viewports.
class HobbiesClubDetailsScreen extends StatefulWidget {
  final HobbiesClub? club;
  final HobbiesClubDetailsState state;
  final String? errorMessage;
  final bool isAccessBlocked;
  final List<HobbiesClubMemberPreview>? members;
  final VoidCallback? onBackTap;
  final VoidCallback? onRetry;
  final VoidCallback? onJoinClubTap;
  final VoidCallback? onRequestJoinTap;
  final VoidCallback? onCancelRequestTap;
  final VoidCallback? onLeaveClubTap;
  final VoidCallback? onDiscussionsTap;
  final VoidCallback? onManageClubTap;

  const HobbiesClubDetailsScreen({
    super.key,
    this.club,
    this.state = HobbiesClubDetailsState.ready,
    this.errorMessage,
    this.isAccessBlocked = false,
    this.members,
    this.onBackTap,
    this.onRetry,
    this.onJoinClubTap,
    this.onRequestJoinTap,
    this.onCancelRequestTap,
    this.onLeaveClubTap,
    this.onDiscussionsTap,
    this.onManageClubTap,
  });

  @override
  State<HobbiesClubDetailsScreen> createState() =>
      _HobbiesClubDetailsScreenState();
}

class _HobbiesClubDetailsScreenState extends State<HobbiesClubDetailsScreen> {
  HobbiesClub? _activeClub;
  List<HobbiesClubMemberPreview>? _activeMembers;

  static const List<List<Color>> _bannerGradients = <List<Color>>[
    <Color>[Color(0xFF064E3B), Color(0xFF0D9488)], // Teal forest
    <Color>[Color(0xFF1E3A8A), Color(0xFF3B82F6)], // Oceanic blue
    <Color>[Color(0xFF78350F), Color(0xFFD97706)], // Warm amber earth
    <Color>[Color(0xFF4C1D95), Color(0xFF8B5CF6)], // Deep violet
    <Color>[Color(0xFF134E4A), Color(0xFF14B8A6)], // Emerald mint
    <Color>[Color(0xFF831843), Color(0xFFEC4899)], // Rose magenta
    <Color>[Color(0xFF1E293B), Color(0xFF475569)], // Slate dark
    <Color>[Color(0xFF7C2D12), Color(0xFFEA580C)], // Terracotta orange
    <Color>[Color(0xFF065F46), Color(0xFF10B981)], // Forest green
  ];

  @override
  void initState() {
    super.initState();
    _syncAuthorizedData();
  }

  @override
  void didUpdateWidget(HobbiesClubDetailsScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncAuthorizedData();
  }

  void _syncAuthorizedData() {
    if (widget.isAccessBlocked ||
        widget.state != HobbiesClubDetailsState.ready ||
        widget.club == null) {
      // Fail-closed: immediately purge any previously held club/member state.
      _activeClub = null;
      _activeMembers = null;
      return;
    }

    _activeClub = widget.club;
    final bool isClosed = _activeClub!.isClosed == true ||
        _activeClub!.membershipStatus == HobbiesClubMembershipStatus.closed;
    final bool canViewMembers =
        !isClosed && (_activeClub!.membershipStatus?.isMemberOrOwner ?? false);
    _activeMembers = canViewMembers && widget.members != null
        ? List<HobbiesClubMemberPreview>.unmodifiable(widget.members!)
        : null;
  }

  bool get _isClosedClub =>
      _activeClub != null &&
      (_activeClub!.isClosed == true ||
          _activeClub!.membershipStatus == HobbiesClubMembershipStatus.closed);

  @override
  Widget build(BuildContext context) {
    final bool showActionBar = !widget.isAccessBlocked &&
        widget.state == HobbiesClubDetailsState.ready &&
        _activeClub != null;

    return AndrilHobbiesScaffold(
      bottomNavigationBar: showActionBar
          ? _buildPersistentBottomBar(context, _activeClub!)
          : null,
      body: Column(
        children: <Widget>[
          _buildTopBar(context),
          Expanded(child: _buildBody(context)),
        ],
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final String headerTitle = _activeClub != null &&
            widget.state == HobbiesClubDetailsState.ready &&
            !widget.isAccessBlocked &&
            !_isClosedClub
        ? 'Club Details'
        : 'Club Overview';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 10.0),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      child: Row(
        children: <Widget>[
          Semantics(
            button: true,
            label: 'Back to Clubs Directory',
            child: IconButton(
              key: const Key('hobbies_club_details_back_button'),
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
              headerTitle,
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
        ],
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    if (widget.isAccessBlocked ||
        widget.state == HobbiesClubDetailsState.accessDenied) {
      return _buildAccessDeniedState();
    }

    switch (widget.state) {
      case HobbiesClubDetailsState.loading:
        return _buildLoadingSkeleton();
      case HobbiesClubDetailsState.error:
        return _buildErrorState();
      case HobbiesClubDetailsState.unavailable:
        return _buildUnavailableState();
      case HobbiesClubDetailsState.empty:
        return _buildEmptyState();
      case HobbiesClubDetailsState.accessDenied:
        return _buildAccessDeniedState();
      case HobbiesClubDetailsState.ready:
        if (_activeClub == null) {
          return _buildUnavailableState();
        }
        if (_isClosedClub) {
          return _buildClosedClubState();
        }
        return _buildReadyDetails(context, _activeClub!);
    }
  }

  Widget _buildReadyDetails(BuildContext context, HobbiesClub club) {
    final List<Color> gradient =
        _bannerGradients[club.bannerIndex.abs() % _bannerGradients.length];
    final String locationDisplay =
        (club.location != null && club.location!.trim().isNotEmpty)
            ? club.location!
            : 'Location unavailable';
    final String createdYearDisplay = club.createdAtYear != null
        ? 'Est. ${club.createdAtYear}'
        : 'Established date unavailable';

    return SingleChildScrollView(
      key: const Key('hobbies_club_details_scroll_view'),
      physics: const AlwaysScrollableScrollPhysics(
        parent: BouncingScrollPhysics(),
      ),
      padding: const EdgeInsets.fromLTRB(16.0, 14.0, 16.0, 24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Hero Banner Card
          Container(
            key: const Key('hobbies_club_details_hero_card'),
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: gradient,
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20.0),
            ),
            padding: const EdgeInsets.all(16.0),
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
                        horizontal: 8.0,
                        vertical: 3.0,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.22),
                        borderRadius: BorderRadius.circular(10.0),
                      ),
                      child: Text(
                        club.category,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    HobbiesClubPrivacyBadge(isPrivate: club.isPrivate),
                    if (club.membershipStatus != null &&
                        club.membershipStatus !=
                            HobbiesClubMembershipStatus.notMember)
                      HobbiesClubMembershipBadge(status: club.membershipStatus),
                  ],
                ),
                const SizedBox(height: 12.0),
                Text(
                  club.name,
                  style: const TextStyle(
                    fontSize: 20.0,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                    letterSpacing: -0.3,
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 8.0),
                Wrap(
                  spacing: 12.0,
                  runSpacing: 4.0,
                  children: <Widget>[
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.location_on_outlined,
                          size: 13.0,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 4.0),
                        Flexible(
                          child: Text(
                            locationDisplay,
                            style: const TextStyle(
                              fontSize: 12.0,
                              color: Colors.white70,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 12.0,
                          color: Colors.white70,
                        ),
                        const SizedBox(width: 4.0),
                        Text(
                          createdYearDisplay,
                          style: const TextStyle(
                            fontSize: 12.0,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14.0),

          // Status Notice Banner (when applicable)
          _buildStatusNotice(club),

          // Capacity Card
          Container(
            key: const Key('hobbies_club_details_capacity_section'),
            width: double.infinity,
            padding: const EdgeInsets.all(16.0),
            decoration: _sectionCardDecoration(),
            child: HobbiesClubCapacityBar(club: club),
          ),
          const SizedBox(height: 14.0),

          // About & Tags Card
          _buildAboutSection(club),
          const SizedBox(height: 14.0),

          // Rules Card
          _buildRulesSection(club),
          const SizedBox(height: 14.0),

          // Membership Standing & Roster Summary Card
          _buildMembershipSection(club),
          const SizedBox(height: 14.0),

          // Discussions Card (read-only / integration pending)
          _buildDiscussionsSection(club),
        ],
      ),
    );
  }

  Widget _buildStatusNotice(HobbiesClub club) {
    if (club.membershipStatus == HobbiesClubMembershipStatus.pendingApproval) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14.0),
        child: Container(
          key: const Key('hobbies_club_details_pending_banner'),
          padding: const EdgeInsets.all(14.0),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Row(
            children: <Widget>[
              const Icon(
                Icons.hourglass_top_rounded,
                size: 20.0,
                color: Color(0xFF92400E),
              ),
              const SizedBox(width: 10.0),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      'Membership Request Pending',
                      style: TextStyle(
                        fontSize: 13.0,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF92400E),
                      ),
                    ),
                    SizedBox(height: 2.0),
                    Text(
                      'The club organizer is reviewing your request. Member features unlock upon approval.',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFFB45309),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (club.isPremiumExpiredBlocked &&
        club.membershipStatus == HobbiesClubMembershipStatus.notMember) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14.0),
        child: Container(
          key: const Key('hobbies_club_details_premium_expired_banner'),
          padding: const EdgeInsets.all(14.0),
          decoration: BoxDecoration(
            color: const Color(0xFFFEF2F2),
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: const Color(0xFFFECACA)),
          ),
          child: const Row(
            children: <Widget>[
              Icon(
                Icons.info_outline_rounded,
                color: HobbiesTheme.errorColor,
              ),
              SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  'New joins are paused because this club exceeds the free capacity limit after premium expiry.',
                  style: TextStyle(
                    fontSize: 12.0,
                    color: HobbiesTheme.errorColor,
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    if (club.isAtCapacity &&
        club.membershipStatus == HobbiesClubMembershipStatus.notMember) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14.0),
        child: Container(
          key: const Key('hobbies_club_details_capacity_banner'),
          padding: const EdgeInsets.all(14.0),
          decoration: BoxDecoration(
            color: const Color(0xFFFFFBEB),
            borderRadius: BorderRadius.circular(16.0),
            border: Border.all(color: const Color(0xFFFDE68A)),
          ),
          child: Row(
            children: <Widget>[
              const Icon(Icons.lock_clock_rounded, color: Color(0xFFB45309)),
              const SizedBox(width: 10.0),
              Expanded(
                child: Text(
                  'Club has reached its maximum capacity of ${club.maxCapacity} members.',
                  style: const TextStyle(
                    fontSize: 12.0,
                    color: Color(0xFFB45309),
                    height: 1.35,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildAboutSection(HobbiesClub club) {
    return Container(
      key: const Key('hobbies_club_details_about_section'),
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: _sectionCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'About Club',
            style: TextStyle(
              fontSize: 15.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 8.0),
          Text(
            club.description,
            style: const TextStyle(
              fontSize: 13.0,
              color: HobbiesTheme.textSecondary,
              height: 1.45,
            ),
          ),
          if (club.tags.isNotEmpty) ...[
            const SizedBox(height: 14.0),
            Wrap(
              spacing: 6.0,
              runSpacing: 6.0,
              children: club.tags.map((tag) {
                return Container(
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
                );
              }).toList(),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRulesSection(HobbiesClub club) {
    return Container(
      key: const Key('hobbies_club_details_rules_section'),
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: _sectionCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Icon(
                Icons.rule_folder_outlined,
                size: 18.0,
                color: Color(0xFF064E3B),
              ),
              SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  'Community Guidelines & Rules',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: HobbiesTheme.textDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10.0),
          if (club.rules.isEmpty)
            const Text(
              'No community rules published yet.',
              style: TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
              ),
            )
          else
            ...club.rules.asMap().entries.map((entry) {
              final int index = entry.key + 1;
              final String rule = entry.value;
              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      width: 20.0,
                      height: 20.0,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: Color(0xFFE6FAF4),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$index',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF064E3B),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10.0),
                    Expanded(
                      child: Text(
                        rule,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: HobbiesTheme.textSecondary,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            }),
        ],
      ),
    );
  }

  Widget _buildMembershipSection(HobbiesClub club) {
    final String standingLabel = switch (club.membershipStatus) {
      HobbiesClubMembershipStatus.owner => 'Creator (Organizer)',
      HobbiesClubMembershipStatus.member => 'Active Member',
      HobbiesClubMembershipStatus.pendingApproval => 'Request Pending Approval',
      HobbiesClubMembershipStatus.notMember => 'Not a Member',
      HobbiesClubMembershipStatus.clubFull => 'Club Full',
      HobbiesClubMembershipStatus.closed => 'Club Closed',
      null => 'Membership Status Unavailable',
    };

    final String membersHeading = club.memberCount != null
        ? 'Club Members (${club.memberCount})'
        : 'Club Members (Count Unavailable)';

    final bool isAuthorizedMember =
        club.membershipStatus?.isMemberOrOwner ?? false;

    return Container(
      key: const Key('hobbies_club_details_membership_section'),
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: _sectionCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const Icon(
                Icons.groups_outlined,
                size: 18.0,
                color: Color(0xFF064E3B),
              ),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  membersHeading,
                  style: const TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: HobbiesTheme.textDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8.0),
          Text(
            'Your Status: $standingLabel',
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: HobbiesTheme.textDark,
            ),
          ),
          const SizedBox(height: 10.0),
          if (!isAuthorizedMember)
            const Text(
              'Member roster is visible only to active club members.',
              style: TextStyle(
                fontSize: 12.0,
                color: HobbiesTheme.textSecondary,
              ),
            )
          else if (_activeMembers == null)
            const Text(
              'Member roster pending M5 backend integration.',
              style: TextStyle(
                fontSize: 12.0,
                color: HobbiesTheme.textSecondary,
              ),
            )
          else if (_activeMembers!.isEmpty)
            const Text(
              'No member records returned.',
              style: TextStyle(
                fontSize: 12.0,
                color: HobbiesTheme.textSecondary,
              ),
            )
          else
            SingleChildScrollView(
              key: const Key('hobbies_club_details_members_roster'),
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _activeMembers!.take(6).map((member) {
                  final String trimmedName = member.displayName.trim();
                  final String initial = trimmedName.isNotEmpty
                      ? trimmedName.substring(0, 1).toUpperCase()
                      : '?';
                  final String firstName = trimmedName.isNotEmpty
                      ? trimmedName.split(' ').first
                      : 'Member';
                  return Padding(
                    padding: const EdgeInsets.only(right: 12.0),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        CircleAvatar(
                          radius: 20.0,
                          backgroundColor: const Color(0xFFE6FAF4),
                          child: Text(
                            initial,
                            style: const TextStyle(
                              fontSize: 14.0,
                              fontWeight: FontWeight.w700,
                              color: Color(0xFF064E3B),
                            ),
                          ),
                        ),
                        const SizedBox(height: 4.0),
                        SizedBox(
                          width: 60.0,
                          child: Text(
                            firstName,
                            style: const TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.w600,
                              color: HobbiesTheme.textDark,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                          ),
                        ),
                        if (member.role != null)
                          Text(
                            member.role!.label,
                            style: const TextStyle(
                              fontSize: 9.5,
                              color: HobbiesTheme.textSecondary,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildDiscussionsSection(HobbiesClub club) {
    final bool isAuthorized = club.membershipStatus?.isMemberOrOwner ?? false;
    final String lockMessage =
        club.membershipStatus == HobbiesClubMembershipStatus.pendingApproval
            ? 'Discussion access is locked while your join request is pending.'
            : 'Club discussions and moments are visible only to active members.';

    return Container(
      key: const Key('hobbies_club_details_discussions_section'),
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: _sectionCardDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            children: <Widget>[
              Icon(
                Icons.forum_outlined,
                size: 18.0,
                color: Color(0xFF064E3B),
              ),
              SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  'Club Discussions',
                  style: TextStyle(
                    fontSize: 15.0,
                    fontWeight: FontWeight.w700,
                    color: HobbiesTheme.textDark,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10.0),
          if (!isAuthorized)
            Container(
              padding: const EdgeInsets.all(12.0),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(12.0),
                border: Border.all(color: const Color(0xFFE2E8F0)),
              ),
              child: Row(
                children: <Widget>[
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 18.0,
                    color: HobbiesTheme.textSecondary,
                  ),
                  const SizedBox(width: 10.0),
                  Expanded(
                    child: Text(
                      lockMessage,
                      style: const TextStyle(
                        fontSize: 12.0,
                        color: HobbiesTheme.textSecondary,
                        height: 1.35,
                      ),
                    ),
                  ),
                ],
              ),
            )
          else
            const Text(
              'Club discussions feed is pending M5 messaging integration.',
              style: TextStyle(
                fontSize: 12.5,
                color: HobbiesTheme.textSecondary,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPersistentBottomBar(BuildContext context, HobbiesClub club) {
    return Container(
      key: const Key('hobbies_club_details_action_bar'),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: Color(0xFFE2E8F0)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16.0, 12.0, 16.0, 12.0),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final double textScale =
                  MediaQuery.textScalerOf(context).scale(1.0);
              final bool stackActions =
                  constraints.maxWidth < 340.0 || textScale > 1.3;
              return _buildBottomActions(club, stackActions: stackActions);
            },
          ),
        ),
      ),
    );
  }

  Widget _buildBottomActions(
    HobbiesClub club, {
    required bool stackActions,
  }) {
    if (_isClosedClub) {
      return _buildDisabledAction(
        key: const Key('hobbies_club_details_primary_action'),
        icon: Icons.archive_outlined,
        label: 'Club Closed',
      );
    }

    if (club.membershipStatus == HobbiesClubMembershipStatus.owner) {
      final Widget manageBtn = _buildElevatedAction(
        key: const Key('hobbies_club_details_manage_action'),
        icon: Icons.admin_panel_settings_rounded,
        label: 'Manage Club',
        onPressed: widget.onManageClubTap,
      );
      final Widget discussionsBtn = _buildOutlinedAction(
        key: const Key('hobbies_club_details_discussions_action'),
        icon: Icons.forum_outlined,
        label: 'Discussions',
        onPressed: widget.onDiscussionsTap,
        foregroundColor: const Color(0xFF064E3B),
        borderColor: const Color(0xFF064E3B),
      );
      return _pairActions(manageBtn, discussionsBtn, stackActions: stackActions);
    }

    if (club.membershipStatus == HobbiesClubMembershipStatus.member) {
      final Widget discussionsBtn = _buildElevatedAction(
        key: const Key('hobbies_club_details_discussions_action'),
        icon: Icons.forum_outlined,
        label: 'Open Discussions',
        onPressed: widget.onDiscussionsTap,
      );
      final Widget leaveBtn = _buildOutlinedAction(
        key: const Key('hobbies_club_details_leave_action'),
        icon: Icons.exit_to_app_rounded,
        label: 'Leave Club',
        onPressed: widget.onLeaveClubTap,
        foregroundColor: HobbiesTheme.errorColor,
        borderColor: HobbiesTheme.errorColor,
      );
      return _pairActions(
        discussionsBtn,
        leaveBtn,
        stackActions: stackActions,
      );
    }

    if (club.membershipStatus == HobbiesClubMembershipStatus.pendingApproval) {
      return _buildOutlinedAction(
        key: const Key('hobbies_club_details_primary_action'),
        icon: Icons.hourglass_top_rounded,
        label: 'Request Pending (Cancel)',
        onPressed: widget.onCancelRequestTap,
        foregroundColor: const Color(0xFF92400E),
        borderColor: const Color(0xFFFDE68A),
        backgroundColor: const Color(0xFFFEF3C7),
      );
    }

    if (club.isPremiumExpiredBlocked) {
      return _buildDisabledAction(
        key: const Key('hobbies_club_details_primary_action'),
        icon: Icons.info_outline_rounded,
        label: 'Joining Paused (Limit Reached)',
        foregroundColor: HobbiesTheme.errorColor,
        borderColor: const Color(0xFFFECACA),
      );
    }

    if (club.isAtCapacity ||
        club.membershipStatus == HobbiesClubMembershipStatus.clubFull) {
      return _buildDisabledAction(
        key: const Key('hobbies_club_details_primary_action'),
        icon: Icons.block_rounded,
        label: 'Club Full',
      );
    }

    if (club.requiresRequest) {
      return _buildElevatedAction(
        key: const Key('hobbies_club_details_primary_action'),
        icon: Icons.send_rounded,
        label: 'Request to Join Club',
        onPressed: widget.onRequestJoinTap,
      );
    }

    if (club.canJoinDirectly) {
      return _buildElevatedAction(
        key: const Key('hobbies_club_details_primary_action'),
        icon: Icons.group_add_rounded,
        label: 'Join Club',
        onPressed: widget.onJoinClubTap,
      );
    }

    return _buildDisabledAction(
      key: const Key('hobbies_club_details_primary_action'),
      icon: Icons.lock_outline_rounded,
      label: 'Admission Unavailable',
    );
  }

  Widget _pairActions(
    Widget primary,
    Widget secondary, {
    required bool stackActions,
  }) {
    if (stackActions) {
      return Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          primary,
          const SizedBox(height: 8.0),
          secondary,
        ],
      );
    }
    return Row(
      children: <Widget>[
        Expanded(flex: 3, child: primary),
        const SizedBox(width: 10.0),
        Expanded(flex: 2, child: secondary),
      ],
    );
  }

  Widget _buildElevatedAction({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
  }) {
    final bool enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: SizedBox(
        width: double.infinity,
        height: 46.0,
        child: ElevatedButton.icon(
          key: key,
          onPressed: onPressed,
          icon: Icon(icon, size: 17.0),
          label: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.0, fontWeight: FontWeight.w700),
          ),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF064E3B),
            foregroundColor: Colors.white,
            disabledBackgroundColor: const Color(0xFFE2E8F0),
            disabledForegroundColor: const Color(0xFF94A3B8),
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.0),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildOutlinedAction({
    required Key key,
    required IconData icon,
    required String label,
    required VoidCallback? onPressed,
    required Color foregroundColor,
    required Color borderColor,
    Color? backgroundColor,
  }) {
    final bool enabled = onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      label: label,
      child: SizedBox(
        width: double.infinity,
        height: 46.0,
        child: OutlinedButton.icon(
          key: key,
          onPressed: onPressed,
          icon: Icon(icon, size: 17.0),
          label: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.0, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: foregroundColor,
            backgroundColor: enabled ? backgroundColor : const Color(0xFFF8FAFC),
            disabledForegroundColor: const Color(0xFF94A3B8),
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            side: BorderSide(
              color: enabled ? borderColor : const Color(0xFFE2E8F0),
            ),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.0),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDisabledAction({
    required Key key,
    required IconData icon,
    required String label,
    Color foregroundColor = const Color(0xFF64748B),
    Color borderColor = const Color(0xFFE2E8F0),
  }) {
    return Semantics(
      button: true,
      enabled: false,
      label: label,
      child: SizedBox(
        width: double.infinity,
        height: 46.0,
        child: OutlinedButton.icon(
          key: key,
          onPressed: null,
          icon: Icon(icon, size: 17.0),
          label: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 13.0, fontWeight: FontWeight.w700),
          ),
          style: OutlinedButton.styleFrom(
            foregroundColor: foregroundColor,
            disabledForegroundColor: foregroundColor,
            backgroundColor: const Color(0xFFF8FAFC),
            padding: const EdgeInsets.symmetric(horizontal: 12.0),
            side: BorderSide(color: borderColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14.0),
            ),
          ),
        ),
      ),
    );
  }

  BoxDecoration _sectionCardDecoration() {
    return BoxDecoration(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16.0),
      border: Border.all(color: const Color(0xFFE2E8F0)),
    );
  }

  Widget _buildScrollablePlaceholder({
    required Widget child,
    Key? key,
  }) {
    return LayoutBuilder(
      builder: (context, constraints) {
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

  Widget _buildClosedClubState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_club_details_closed_notice'),
      child: const Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.archive_outlined,
            size: 48.0,
            color: Color(0xFF475569),
          ),
          SizedBox(height: 12.0),
          Text(
            'Club Closed',
            style: TextStyle(
              fontSize: 17.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 6.0),
          Text(
            'This club is closed. Club details, member roster, and discussions are restricted.',
            style: TextStyle(fontSize: 13.0, color: HobbiesTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildUnavailableState() {
    return _buildScrollablePlaceholder(
      key: const Key('hobbies_club_details_unavailable_state'),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 64.0,
            height: 64.0,
            decoration: const BoxDecoration(
              color: Color(0xFFE6FAF4),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.groups_outlined,
              color: Color(0xFF0F766E),
              size: 32.0,
            ),
          ),
          const SizedBox(height: 16.0),
          const Text(
            'Club Details Integration Pending',
            style: TextStyle(
              fontSize: 17.0,
              fontWeight: FontWeight.w700,
              color: HobbiesTheme.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 6.0),
          const Text(
            'Club details and membership services are pending M5 OpenAPI contract integration.',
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
      key: const Key('hobbies_club_details_empty_state'),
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
            'This club record is unavailable or has no details to display.',
            style: TextStyle(fontSize: 13.0, color: HobbiesTheme.textSecondary),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingSkeleton() {
    return SingleChildScrollView(
      key: const Key('hobbies_club_details_loading_skeleton'),
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            height: 150.0,
            decoration: BoxDecoration(
              color: const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(20.0),
            ),
          ),
          const SizedBox(height: 14.0),
          Container(
            height: 76.0,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16.0),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
          ),
          const SizedBox(height: 14.0),
          Container(
            height: 120.0,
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
      key: const Key('hobbies_club_details_error_banner'),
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
            widget.errorMessage ?? 'Unable to load club details',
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
              key: const Key('hobbies_club_details_retry_button'),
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
      key: const Key('hobbies_club_details_access_denied'),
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
            'Club Access Restricted',
            style: TextStyle(
              fontSize: 16.0,
              fontWeight: FontWeight.w800,
              color: HobbiesTheme.textDark,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 6.0),
          Text(
            'You do not have permission to view this club or access has been revoked.',
            style: TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
