import 'package:flutter/foundation.dart';

/// DTO representing an individual learning goal item in setup.
@immutable
class LearningGoalItemDto {
  final String goalId;
  final String text;

  const LearningGoalItemDto({
    required this.goalId,
    required this.text,
  });

  factory LearningGoalItemDto.fromJson(Map<String, dynamic> json) {
    final id = json['goalId'] ?? json['goal_id'] ?? json['id'];
    final text = json['text'];
    if (id is! String || id.trim().isEmpty) {
      throw const FormatException('Missing or invalid goalId');
    }
    if (text is! String) {
      throw const FormatException('Missing or invalid goal text');
    }
    return LearningGoalItemDto(
      goalId: id.trim(),
      text: text,
    );
  }

  Map<String, dynamic> toJson() => {
        'goalId': goalId,
        'text': text,
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LearningGoalItemDto &&
          other.goalId == goalId &&
          other.text == text);

  @override
  int get hashCode => Object.hash(goalId, text);
}

/// DTO representing the authoritative snapshot returned by GET /api/v1/learning/setup.
@immutable
class LearningSetupSnapshotDto {
  final String revision;
  final List<String> teachingSkills;
  final List<String> learningSkills;
  final List<LearningGoalItemDto> goals;

  const LearningSetupSnapshotDto({
    required this.revision,
    this.teachingSkills = const [],
    this.learningSkills = const [],
    this.goals = const [],
  });

  factory LearningSetupSnapshotDto.fromJson(Map<String, dynamic> json) {
    final revision = json['revision'];
    if (revision is! String || revision.trim().isEmpty) {
      throw const FormatException('Missing or invalid revision token');
    }

    final teachingList = json['teachingSkills'] ?? json['teaching_skills'];
    final learningList = json['learningSkills'] ?? json['learning_skills'];
    final goalsList = json['goals'];

    List<String> skills(Object? value) {
      if (value is! List)
        throw const FormatException('Incomplete setup response');
      final result = <String>[];
      for (final item in value) {
        if (item is! String || item.trim().isEmpty || result.contains(item)) {
          throw const FormatException('Invalid setup response');
        }
        result.add(item);
      }
      return result;
    }

    final teaching = skills(teachingList);
    final learning = skills(learningList);
    if (goalsList is! List)
      throw const FormatException('Incomplete setup response');
    final parsedGoals = <LearningGoalItemDto>[];
    final goalIds = <String>{};
    for (final item in goalsList) {
      if (item is! Map<String, dynamic>)
        throw const FormatException('Invalid setup response');
      final goal = LearningGoalItemDto.fromJson(item);
      if (!goalIds.add(goal.goalId))
        throw const FormatException('Invalid setup response');
      parsedGoals.add(goal);
    }

    return LearningSetupSnapshotDto(
      revision: revision,
      teachingSkills: List.unmodifiable(teaching),
      learningSkills: List.unmodifiable(learning),
      goals: List.unmodifiable(parsedGoals),
    );
  }

  Map<String, dynamic> toJson() => {
        'revision': revision,
        'teachingSkills': teachingSkills,
        'learningSkills': learningSkills,
        'goals': goals.map((g) => g.toJson()).toList(),
      };

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is LearningSetupSnapshotDto &&
          other.revision == revision &&
          listEquals(other.teachingSkills, teachingSkills) &&
          listEquals(other.learningSkills, learningSkills) &&
          listEquals(other.goals, goals));

  @override
  int get hashCode => Object.hash(
        revision,
        Object.hashAll(teachingSkills),
        Object.hashAll(learningSkills),
        Object.hashAll(goals),
      );
}
