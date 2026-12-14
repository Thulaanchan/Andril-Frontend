import '../../../../core/network/api_client/andril_api_client.dart';
import '../../../../core/security/session/session_controller.dart';
import '../presentation/screens/learning_xp_screen.dart';

enum LearningXpLoadOutcome { ready, accessDenied, unavailable, error }

class LearningXpLoadResult {
  const LearningXpLoadResult({
    required this.outcome,
    this.snapshot,
    this.message,
  });

  final LearningXpLoadOutcome outcome;
  final LearningXpSnapshot? snapshot;
  final String? message;
}

/// Authoritative Learning XP read via GET /api/learning/xp (no client-side awards).
class LearningXpReadRepository {
  const LearningXpReadRepository(this._api);

  final AndrilApiClient _api;

  Future<LearningXpLoadResult> load(
    BackendSession session, {
    int limit = 50,
  }) async {
    if (limit < 1 || limit > 100) {
      return const LearningXpLoadResult(
        outcome: LearningXpLoadOutcome.error,
        message: 'Invalid request.',
      );
    }
    try {
      final json = await _api.requestLearningXp(session, limit: limit);
      final outcome = (json['outcome'] as String?)?.trim() ?? '';
      switch (outcome.toLowerCase()) {
        case 'available':
          return _parseAvailable(json);
        case 'denied':
          return const LearningXpLoadResult(
            outcome: LearningXpLoadOutcome.accessDenied,
          );
        case 'unavailable':
          return const LearningXpLoadResult(
            outcome: LearningXpLoadOutcome.unavailable,
          );
        default:
          return const LearningXpLoadResult(
            outcome: LearningXpLoadOutcome.error,
            message: 'Unexpected XP response.',
          );
      }
    } on HandoffFailure catch (e) {
      if (e.issue == HandoffIssue.forbidden) {
        return const LearningXpLoadResult(
          outcome: LearningXpLoadOutcome.accessDenied,
        );
      }
      if (e.issue == HandoffIssue.reauthenticationRequired) {
        return const LearningXpLoadResult(
          outcome: LearningXpLoadOutcome.accessDenied,
        );
      }
      return const LearningXpLoadResult(
        outcome: LearningXpLoadOutcome.unavailable,
      );
    } catch (_) {
      return const LearningXpLoadResult(
        outcome: LearningXpLoadOutcome.unavailable,
      );
    }
  }

  LearningXpLoadResult _parseAvailable(Map<String, Object?> json) {
    final totalRaw = json['Total'] ?? json['total'];
    final total = totalRaw is num ? totalRaw.toInt() : null;
    if (total == null || total < 0) {
      return const LearningXpLoadResult(
        outcome: LearningXpLoadOutcome.unavailable,
      );
    }
    Map<String, Object?>? progressMap;
    final progress = json['Progress'] ?? json['progress'];
    if (progress is Map) {
      progressMap = Map<String, Object?>.from(progress);
    }
    String? levelLabel;
    int? level;
    double? progressValue;
    final achievements = <String>[];
    if (progressMap != null) {
      final levelText =
          (progressMap['Level'] ?? progressMap['level']) as String?;
      if (levelText != null && levelText.trim().isNotEmpty) {
        levelLabel = levelText.trim();
      }
      final ach = progressMap['Achievements'] ?? progressMap['achievements'];
      if (ach is List) {
        for (final item in ach) {
          if (item is String && item.trim().isNotEmpty) {
            achievements.add(item.trim());
          }
        }
      }
      final progressTotal = progressMap['Total'] ?? progressMap['total'];
      if (progressTotal is num && total > 0) {
        progressValue = (progressTotal.toInt() / total).clamp(0.0, 1.0);
      }
    }
    final recent = <String>[];
    final entries = json['Entries'] ?? json['entries'];
    if (entries is List) {
      for (final raw in entries) {
        if (raw is! Map) continue;
        final amount = raw['Amount'] ?? raw['amount'];
        final credited =
            (raw['CreditedAtUtc'] ?? raw['creditedAtUtc']) as String?;
        if (amount is num) {
          final suffix = credited != null && credited.isNotEmpty
              ? ' · $credited'
              : '';
          recent.add('+${amount.toInt()} XP$suffix');
        }
      }
    }
    return LearningXpLoadResult(
      outcome: LearningXpLoadOutcome.ready,
      snapshot: LearningXpSnapshot(
        balance: total,
        level: level,
        levelLabel: levelLabel,
        progress: progressValue,
        achievements: achievements,
        recentActivity: recent,
      ),
    );
  }
}