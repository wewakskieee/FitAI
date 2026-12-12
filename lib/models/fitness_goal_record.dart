import 'fitness_goal.dart';
import 'user_profile.dart';

/// Lifecycle status for tracked fitness goal entries.
enum GoalStatus {
  active,
  completed,
  archived;

  static GoalStatus fromStorage(String? value) {
    return GoalStatus.values.firstWhere(
      (s) => s.name == value,
      orElse: () => GoalStatus.active,
    );
  }
}

/// Persistent fitness goal record stored in SQLite (`fitness_goals`).
class FitnessGoalRecord {
  const FitnessGoalRecord({
    required this.id,
    this.userId = UserProfile.defaultUserId,
    required this.goalType,
    required this.targetValue,
    required this.unit,
    required this.startDate,
    this.endDate,
    this.status = GoalStatus.active,
  });

  final String id;
  final String userId;
  final FitnessGoal goalType;
  final double targetValue;
  final String unit;
  final DateTime startDate;
  final DateTime? endDate;
  final GoalStatus status;

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'user_id': userId,
      'goal_type': goalType.name,
      'target_value': targetValue,
      'unit': unit,
      'start_date': startDate.toIso8601String(),
      'end_date': endDate?.toIso8601String(),
      'status': status.name,
    };
  }

  factory FitnessGoalRecord.fromDbMap(Map<String, Object?> map) {
    return FitnessGoalRecord(
      id: map['id'] as String? ?? '',
      userId: map['user_id'] as String? ?? UserProfile.defaultUserId,
      goalType: FitnessGoal.fromStorage(map['goal_type'] as String?),
      targetValue: (map['target_value'] as num?)?.toDouble() ?? 0.0,
      unit: map['unit'] as String? ?? 'kg',
      startDate:
          DateTime.tryParse(map['start_date'] as String? ?? '') ??
          DateTime.now(),
      endDate: DateTime.tryParse(map['end_date'] as String? ?? ''),
      status: GoalStatus.fromStorage(map['status'] as String?),
    );
  }
}
