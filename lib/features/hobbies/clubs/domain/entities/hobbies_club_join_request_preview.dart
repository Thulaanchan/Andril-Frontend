import 'package:flutter/foundation.dart';

/// Review status of a Club join request (CF-06, CF-07).
enum HobbiesClubJoinRequestStatus {
  pending('Pending'),
  approved('Approved'),
  declined('Declined');

  final String label;
  const HobbiesClubJoinRequestStatus(this.label);
}

/// Immutable read-only summary of a Club join request displayed to authorized
/// Club organizers.
@immutable
class HobbiesClubJoinRequestPreview {
  final String requestId;
  final String clubId;
  final String userId;
  final String displayName;
  final String? primaryHobby;
  final String? message;
  final String? requestedAt;
  final HobbiesClubJoinRequestStatus? status;

  const HobbiesClubJoinRequestPreview({
    required this.requestId,
    required this.clubId,
    required this.userId,
    required this.displayName,
    this.primaryHobby,
    this.message,
    this.requestedAt,
    this.status,
  });

  /// Redacts applicant display name and message text from diagnostics.
  @override
  String toString() =>
      'HobbiesClubJoinRequestPreview(requestId: $requestId, clubId: $clubId, userId: $userId, status: ${status?.name ?? 'unavailable'})';

  /// Sample pending join requests strictly for tests and explicit preview harnesses.
  static const List<HobbiesClubJoinRequestPreview> samplePreviewJoinRequests =
      <HobbiesClubJoinRequestPreview>[
    HobbiesClubJoinRequestPreview(
      requestId: 'join_req_01',
      clubId: 'hobbies_my_club_01',
      userId: 'applicant_01',
      displayName: 'Kavindu Perera',
      primaryHobby: 'Acoustic Guitar',
      message: 'Would love to join weekend fingerstyle jam sessions.',
      requestedAt: '2h ago',
      status: HobbiesClubJoinRequestStatus.pending,
    ),
    HobbiesClubJoinRequestPreview(
      requestId: 'join_req_02',
      clubId: 'hobbies_my_club_01',
      userId: 'applicant_02',
      displayName: 'Sithumi Fernando',
      primaryHobby: 'Songwriting',
      message: '',
      requestedAt: 'Yesterday',
      status: HobbiesClubJoinRequestStatus.pending,
    ),
  ];
}
