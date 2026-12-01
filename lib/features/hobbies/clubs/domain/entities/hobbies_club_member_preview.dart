import 'package:flutter/foundation.dart';

/// Read-only role label for member roster summary items in Club Details.
enum HobbiesClubMemberRole {
  owner('Organizer'),
  admin('Admin'),
  moderator('Moderator'),
  member('Member');

  final String label;
  const HobbiesClubMemberRole(this.label);
}

/// Immutable read-only preview item representing an authorized club member
/// on the Club Details and Club Management screens.
@immutable
class HobbiesClubMemberPreview {
  final String userId;
  final String displayName;
  final HobbiesClubMemberRole? role;
  final String? primaryHobby;

  /// Trusted Club scope for which this membership record was verified.
  final String? clubId;

  /// Whether active membership standing in [clubId] was verified server-side.
  final bool? isVerifiedMembership;

  const HobbiesClubMemberPreview({
    required this.userId,
    required this.displayName,
    this.role,
    this.primaryHobby,
    this.clubId,
    this.isVerifiedMembership,
  });

  /// Redacts identifiable display name from diagnostics.
  @override
  String toString() =>
      'HobbiesClubMemberPreview(userId: $userId, role: ${role?.name ?? 'unavailable'})';

  /// Sample member roster fixtures strictly for tests and explicit preview harnesses.
  static const List<HobbiesClubMemberPreview> samplePreviewMembers =
      <HobbiesClubMemberPreview>[
    HobbiesClubMemberPreview(
      userId: 'member_01',
      displayName: 'Arjun Perera',
      role: HobbiesClubMemberRole.owner,
      primaryHobby: 'Photography',
    ),
    HobbiesClubMemberPreview(
      userId: 'member_02',
      displayName: 'Nivetha Raj',
      role: HobbiesClubMemberRole.moderator,
      primaryHobby: 'Outdoors',
    ),
    HobbiesClubMemberPreview(
      userId: 'member_03',
      displayName: 'Dilan Silva',
      role: HobbiesClubMemberRole.member,
      primaryHobby: 'Ceramics',
    ),
  ];

  /// Club-scoped, verified member fixtures for management acceptance tests.
  static const List<HobbiesClubMemberPreview> sampleManageableMembers =
      <HobbiesClubMemberPreview>[
    HobbiesClubMemberPreview(
      userId: 'hobbies_owner_01',
      displayName: 'Arjun Perera',
      role: HobbiesClubMemberRole.owner,
      primaryHobby: 'Photography',
      clubId: 'hobbies_my_club_01',
      isVerifiedMembership: true,
    ),
    HobbiesClubMemberPreview(
      userId: 'member_02',
      displayName: 'Nivetha Raj',
      role: HobbiesClubMemberRole.moderator,
      primaryHobby: 'Outdoors',
      clubId: 'hobbies_my_club_01',
      isVerifiedMembership: true,
    ),
    HobbiesClubMemberPreview(
      userId: 'member_03',
      displayName: 'Dilan Silva',
      role: HobbiesClubMemberRole.member,
      primaryHobby: 'Ceramics',
      clubId: 'hobbies_my_club_01',
      isVerifiedMembership: true,
    ),
  ];
}
