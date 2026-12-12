import 'dart:convert';

import 'fitness_goal.dart';

/// User profile storing personal metrics, fitness goal, and preferences.
class UserProfile {
  const UserProfile({
    this.id = defaultUserId,
    required this.name,
    required this.age,
    required this.heightCm,
    required this.weightKg,
    this.gender = Gender.unspecified,
    required this.fitnessGoal,
    required this.activityLevel,
    required this.targetWeightKg,
    required this.workoutPreferences,
    this.avatarColorIndex = 0,
    required this.updatedAt,
  });

  static const String defaultUserId = 'default_user';

  final String id;
  final String name;
  final int age;
  final double heightCm;
  final double weightKg;
  final Gender gender;
  final FitnessGoal fitnessGoal;
  final ActivityLevel activityLevel;
  final double targetWeightKg;
  final List<WorkoutPreference> workoutPreferences;
  final int avatarColorIndex;
  final DateTime updatedAt;

  // Phase 3 standardized aliases.
  double get height => heightCm;
  double get currentWeight => weightKg;
  double get targetWeight => targetWeightKg;

  /// Up to 2-character initials derived from the user's name for avatar display.
  String get initials {
    final parts = name
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return '?';
    if (parts.length == 1) {
      return parts.first.substring(0, 1).toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  UserProfile copyWith({
    String? id,
    String? name,
    int? age,
    double? heightCm,
    double? weightKg,
    Gender? gender,
    FitnessGoal? fitnessGoal,
    ActivityLevel? activityLevel,
    double? targetWeightKg,
    List<WorkoutPreference>? workoutPreferences,
    int? avatarColorIndex,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id ?? this.id,
      name: name ?? this.name,
      age: age ?? this.age,
      heightCm: heightCm ?? this.heightCm,
      weightKg: weightKg ?? this.weightKg,
      gender: gender ?? this.gender,
      fitnessGoal: fitnessGoal ?? this.fitnessGoal,
      activityLevel: activityLevel ?? this.activityLevel,
      targetWeightKg: targetWeightKg ?? this.targetWeightKg,
      workoutPreferences: workoutPreferences ?? this.workoutPreferences,
      avatarColorIndex: avatarColorIndex ?? this.avatarColorIndex,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'age': age,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'gender': gender.name,
      'fitnessGoal': fitnessGoal.name,
      'activityLevel': activityLevel.name,
      'targetWeightKg': targetWeightKg,
      'workoutPreferences': workoutPreferences.map((p) => p.name).toList(),
      'avatarColorIndex': avatarColorIndex,
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    final rawPrefs = (json['workoutPreferences'] as List<dynamic>? ?? const [])
        .whereType<String>()
        .map(WorkoutPreference.tryFromStorage)
        .whereType<WorkoutPreference>()
        .toList();

    return UserProfile(
      id: (json['id'] as String?)?.trim().isNotEmpty == true
          ? json['id'] as String
          : defaultUserId,
      name: (json['name'] as String? ?? '').trim(),
      age: (json['age'] as num?)?.toInt() ?? 25,
      heightCm: (json['heightCm'] as num?)?.toDouble() ?? 170.0,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 65.0,
      gender: Gender.fromStorage(json['gender'] as String?),
      fitnessGoal: FitnessGoal.fromStorage(json['fitnessGoal'] as String?),
      activityLevel: ActivityLevel.fromStorage(
        json['activityLevel'] as String?,
      ),
      targetWeightKg: (json['targetWeightKg'] as num?)?.toDouble() ?? 65.0,
      workoutPreferences: rawPrefs,
      avatarColorIndex: (json['avatarColorIndex'] as num?)?.toInt() ?? 0,
      updatedAt:
          DateTime.tryParse(json['updatedAt'] as String? ?? '') ??
          DateTime.now(),
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'name': name,
      'age': age,
      'height': heightCm,
      'current_weight': weightKg,
      'target_weight': targetWeightKg,
      'gender': gender.name,
      'fitness_goal': fitnessGoal.name,
      'activity_level': activityLevel.name,
      'workout_preferences': jsonEncode(
        workoutPreferences.map((p) => p.name).toList(),
      ),
      'avatar_color_index': avatarColorIndex,
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory UserProfile.fromDbMap(Map<String, Object?> map) {
    final rawPrefsString = map['workout_preferences'] as String? ?? '[]';
    final decodedPrefs =
        (jsonDecode(rawPrefsString) as List<dynamic>? ?? const [])
            .whereType<String>()
            .map(WorkoutPreference.tryFromStorage)
            .whereType<WorkoutPreference>()
            .toList();

    return UserProfile(
      id: map['id'] as String? ?? defaultUserId,
      name: (map['name'] as String? ?? '').trim(),
      age: (map['age'] as num?)?.toInt() ?? 25,
      heightCm: (map['height'] as num?)?.toDouble() ?? 170.0,
      weightKg: (map['current_weight'] as num?)?.toDouble() ?? 65.0,
      targetWeightKg: (map['target_weight'] as num?)?.toDouble() ?? 65.0,
      gender: Gender.fromStorage(map['gender'] as String?),
      fitnessGoal: FitnessGoal.fromStorage(map['fitness_goal'] as String?),
      activityLevel: ActivityLevel.fromStorage(
        map['activity_level'] as String?,
      ),
      workoutPreferences: decodedPrefs,
      avatarColorIndex: (map['avatar_color_index'] as num?)?.toInt() ?? 0,
      updatedAt:
          DateTime.tryParse(map['updated_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}
