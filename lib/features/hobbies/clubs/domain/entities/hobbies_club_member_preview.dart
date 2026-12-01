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
/// on the Club Details screen.
@immutable
class HobbiesClubMemberPreview {
  final String userId;
  final String displayName;
  final HobbiesClubMemberRole? role;
  final String? primaryHobby;

  const HobbiesClubMemberPreview({
    required this.userId,
    required this.displayName,
    this.role,
    this.primaryHobby,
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
}
