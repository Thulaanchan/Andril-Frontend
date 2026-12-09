import 'package:flutter/foundation.dart';

/// Module scope for XP tracking. Hobbies XP is isolated from Learning & Social.
enum HobbiesXpModuleScope {
  hobbies('hobbies'),
  learning('learning'),
  social('social');

  const HobbiesXpModuleScope(this.wireName);

  final String wireName;
}

/// Server-authoritative Hobbies XP profile snapshot (CF-09 / H93).
@immutable
class HobbiesXpProfile {
  const HobbiesXpProfile({
    required this.currentXp,
    required this.currentLevel,
    required this.levelTitle,
    required this.currentLevelBaseXp,
    required this.nextLevelXp,
    this.eligibleMinutesRecorded = 0,
    this.moduleScope = 'hobbies',
    this.achievements,
  });

  final int currentXp;
  final int currentLevel;
  final String levelTitle;
  final int currentLevelBaseXp;
  final int nextLevelXp;
  final int eligibleMinutesRecorded;
  final String moduleScope;

  /// Null means no verified achievement read is available; empty means the
  /// server explicitly returned no achievements. Unlocks are never computed here.
  final List<HobbiesAchievement>? achievements;

  double get levelProgress {
    final range = nextLevelXp - currentLevelBaseXp;
    if (range <= 0) return 1.0;
    return ((currentXp - currentLevelBaseXp) / range).clamp(0.0, 1.0);
  }

  int get xpNeededForNextLevel => (nextLevelXp - currentXp).clamp(0, 1000000);
}

@immutable
class HobbiesAchievement {
  const HobbiesAchievement(
      {required this.id,
      required this.title,
      required this.description,
      this.unlockedAt,
      this.moduleScope = 'hobbies'});

  final String id;
  final String title;
  final String description;
  final DateTime? unlockedAt;
  final String moduleScope;
}

/// Immutable server-authoritative Hobbies XP ledger entry (H95).
@immutable
class HobbiesXpTransaction {
  const HobbiesXpTransaction({
    required this.id,
    required this.xpDelta,
    required this.description,
    required this.recordedAt,
    this.moduleScope = 'hobbies',
  });

  final String id;
  final int xpDelta;
  final String description;
  final DateTime recordedAt;
  final String moduleScope;
}

/// Guardrails & boundary constants for Hobbies XP UI.
abstract final class HobbiesXpPolicy {
  static const List<String> pendingPolicyParameters = <String>[
    'Idle / inactivity timeout threshold',
    'Unused-minute carry-forward across sessions',
    'Daily XP earning cap',
    'Final level threshold progression table',
    'Premium XP multiplier rules',
    'XP moderation and appeal flow',
  ];

  static const String unavailableNotice =
      'Hobbies XP service is unavailable in this environment. No XP is granted client-side; server-authoritative Learning/Hobbies separation applies.';
}
