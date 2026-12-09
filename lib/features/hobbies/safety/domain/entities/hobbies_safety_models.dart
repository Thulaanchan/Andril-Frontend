import 'package:flutter/foundation.dart';

/// Standard safety reporting reason categories (`CF-14` / H50).
enum HobbiesSafetyReportReason {
  harassment('Harassment or Bullying'),
  hateSpeech('Hate Speech'),
  spam('Spam or Scam'),
  inappropriateContent('Inappropriate Content'),
  other('Other Policy Violation');

  const HobbiesSafetyReportReason(this.label);

  final String label;
}

/// Immutable report submission payload scoped strictly to Hobbies.
@immutable
class HobbiesSafetyReportDraft {
  const HobbiesSafetyReportDraft({
    required this.targetMemberId,
    required this.reason,
    required this.details,
    this.targetContentId,
    this.moduleScope = 'hobbies',
  });

  final String targetMemberId;
  final String? targetContentId;
  final HobbiesSafetyReportReason reason;
  final String details;
  final String moduleScope;
}

/// Blocked member entry in the Hobbies Safety screen (H52).
@immutable
class HobbiesBlockedMember {
  const HobbiesBlockedMember({
    required this.memberId,
    required this.displayName,
    required this.blockedAt,
    this.hobbyLabel = 'Hobbies Member',
  });

  final String memberId;
  final String displayName;
  final String hobbyLabel;
  final DateTime blockedAt;
}

/// Read-only privacy summary for Hobbies module isolation (H44 / H54).
@immutable
class HobbiesPrivacyIsolationSummary {
  const HobbiesPrivacyIsolationSummary({
    this.isDiscoverableInHobbies = true,
    this.hideFromLearningAndSocial = true,
    this.hideOnlineStatusInHobbies = false,
  });

  final bool isDiscoverableInHobbies;
  final bool hideFromLearningAndSocial;
  final bool hideOnlineStatusInHobbies;
}
