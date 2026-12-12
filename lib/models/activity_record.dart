import 'dart:convert';

import 'fitness_goal.dart';
import 'user_profile.dart';

/// Type of logged physical activity.
enum ActivityType { running, workout }

/// Single GPS coordinate sample along a running route.
class RoutePoint {
  const RoutePoint({
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    this.accuracyMeters,
  });

  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final double? accuracyMeters;

  Map<String, dynamic> toJson() {
    return {
      'lat': latitude,
      'lng': longitude,
      'ts': timestamp.toIso8601String(),
      if (accuracyMeters != null) 'acc': accuracyMeters,
    };
  }

  factory RoutePoint.fromJson(Map<String, dynamic> json) {
    return RoutePoint(
      latitude: (json['lat'] as num).toDouble(),
      longitude: (json['lng'] as num).toDouble(),
      timestamp:
          DateTime.tryParse(json['ts'] as String? ?? '') ?? DateTime.now(),
      accuracyMeters: (json['acc'] as num?)?.toDouble(),
    );
  }
}

/// Recorded running session stored in SQLite (`running_sessions`).
class RunningSession {
  RunningSession({
    required this.id,
    this.userId = UserProfile.defaultUserId,
    required this.title,
    double? distanceKm,
    double? distanceMeters,
    int? durationMinutes,
    int? durationSeconds,
    double? averagePace,
    required this.caloriesBurned,
    DateTime? startedAt,
    DateTime? startTime,
    DateTime? endTime,
    this.routeData = const [],
    this.notes,
  }) : startTime = startTime ?? startedAt ?? DateTime.now(),
       durationSeconds = durationSeconds ?? ((durationMinutes ?? 0) * 60),
       distanceMeters = distanceMeters ?? ((distanceKm ?? 0.0) * 1000.0),
       endTime =
           endTime ??
           (startTime ?? startedAt ?? DateTime.now()).add(
             Duration(
               seconds: durationSeconds ?? ((durationMinutes ?? 0) * 60),
             ),
           ),
       averagePace =
           averagePace ??
           _computeAveragePace(
             distanceMeters ?? ((distanceKm ?? 0.0) * 1000.0),
             durationSeconds ?? ((durationMinutes ?? 0) * 60),
           );

  final String id;
  final String userId;
  final String title;
  final DateTime startTime;
  final DateTime endTime;
  final int durationSeconds;
  final double distanceMeters;
  final double? averagePace;
  final int caloriesBurned;
  final List<RoutePoint> routeData;
  final String? notes;

  DateTime get startedAt => startTime;
  double get distanceKm => distanceMeters / 1000.0;
  int get durationMinutes =>
      durationSeconds <= 0 ? 0 : (durationSeconds / 60).round();

  /// Average pace in minutes per kilometer (returns null if distance is 0).
  double? get paceMinPerKm =>
      averagePace ?? _computeAveragePace(distanceMeters, durationSeconds);

  static double? _computeAveragePace(
    double distanceMeters,
    int durationSeconds,
  ) {
    if (distanceMeters <= 0 || durationSeconds <= 0) return null;
    return (durationSeconds / 60.0) / (distanceMeters / 1000.0);
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'title': title,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'durationSeconds': durationSeconds,
      'distanceMeters': distanceMeters,
      'averagePace': averagePace,
      'caloriesBurned': caloriesBurned,
      'routeData': routeData.map((p) => p.toJson()).toList(),
      'notes': notes,
    };
  }

  factory RunningSession.fromJson(Map<String, dynamic> json) {
    final distanceMeters =
        (json['distanceMeters'] as num?)?.toDouble() ??
        (((json['distanceKm'] as num?)?.toDouble() ?? 0.0) * 1000.0);
    final durationSeconds =
        (json['durationSeconds'] as num?)?.toInt() ??
        (((json['durationMinutes'] as num?)?.toInt() ?? 0) * 60);
    final start =
        DateTime.tryParse(
          (json['startTime'] ?? json['startedAt']) as String? ?? '',
        ) ??
        DateTime.now();
    final end =
        DateTime.tryParse(json['endTime'] as String? ?? '') ??
        start.add(Duration(seconds: durationSeconds));

    final rawRoute = (json['routeData'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((m) => RoutePoint.fromJson(Map<String, dynamic>.from(m)))
        .toList();

    return RunningSession(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? UserProfile.defaultUserId,
      title: json['title'] as String? ?? 'Sesi Lari',
      startTime: start,
      endTime: end,
      durationSeconds: durationSeconds,
      distanceMeters: distanceMeters,
      averagePace: (json['averagePace'] as num?)?.toDouble(),
      caloriesBurned: (json['caloriesBurned'] as num?)?.toInt() ?? 0,
      routeData: rawRoute,
      notes: json['notes'] as String?,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'user_id': userId,
      'title': title,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'duration_seconds': durationSeconds,
      'distance_meters': distanceMeters,
      'average_pace': averagePace,
      'calories_burned': caloriesBurned,
      'route_data': jsonEncode(routeData.map((p) => p.toJson()).toList()),
      'notes': notes,
    };
  }

  factory RunningSession.fromDbMap(Map<String, Object?> map) {
    final rawRouteStr = map['route_data'] as String? ?? '[]';
    final decodedRoute = (jsonDecode(rawRouteStr) as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((m) => RoutePoint.fromJson(Map<String, dynamic>.from(m)))
        .toList();

    final start =
        DateTime.tryParse(map['start_time'] as String? ?? '') ?? DateTime.now();
    final durationSecs = (map['duration_seconds'] as num?)?.toInt() ?? 0;

    return RunningSession(
      id: map['id'] as String? ?? '',
      userId: map['user_id'] as String? ?? UserProfile.defaultUserId,
      title: map['title'] as String? ?? 'Sesi Lari',
      startTime: start,
      endTime:
          DateTime.tryParse(map['end_time'] as String? ?? '') ??
          start.add(Duration(seconds: durationSecs)),
      durationSeconds: durationSecs,
      distanceMeters: (map['distance_meters'] as num?)?.toDouble() ?? 0.0,
      averagePace: (map['average_pace'] as num?)?.toDouble(),
      caloriesBurned: (map['calories_burned'] as num?)?.toInt() ?? 0,
      routeData: decodedRoute,
      notes: map['notes'] as String?,
    );
  }
}

/// Relational exercise record belonging to a [WorkoutSession] (`workout_exercises`).
class WorkoutExercise {
  const WorkoutExercise({
    required this.id,
    required this.sessionId,
    required this.exerciseName,
    required this.sets,
    required this.reps,
    required this.weightKg,
    this.restSeconds = 60,
  });

  final String id;
  final String sessionId;
  final String exerciseName;
  final int sets;
  final int reps;
  final double weightKg;
  final int restSeconds;

  double get volume => sets * reps * weightKg;

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'sessionId': sessionId,
      'exerciseName': exerciseName,
      'sets': sets,
      'reps': reps,
      'weightKg': weightKg,
      'restSeconds': restSeconds,
    };
  }

  factory WorkoutExercise.fromJson(Map<String, dynamic> json) {
    return WorkoutExercise(
      id: json['id'] as String? ?? '',
      sessionId: json['sessionId'] as String? ?? '',
      exerciseName: json['exerciseName'] as String? ?? '',
      sets: (json['sets'] as num?)?.toInt() ?? 1,
      reps: (json['reps'] as num?)?.toInt() ?? 10,
      weightKg: (json['weightKg'] as num?)?.toDouble() ?? 0.0,
      restSeconds: (json['restSeconds'] as num?)?.toInt() ?? 60,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'session_id': sessionId,
      'exercise_name': exerciseName,
      'sets': sets,
      'reps': reps,
      'weight_kg': weightKg,
      'rest_seconds': restSeconds,
    };
  }

  factory WorkoutExercise.fromDbMap(Map<String, Object?> map) {
    return WorkoutExercise(
      id: map['id'] as String? ?? '',
      sessionId: map['session_id'] as String? ?? '',
      exerciseName: map['exercise_name'] as String? ?? '',
      sets: (map['sets'] as num?)?.toInt() ?? 1,
      reps: (map['reps'] as num?)?.toInt() ?? 10,
      weightKg: (map['weight_kg'] as num?)?.toDouble() ?? 0.0,
      restSeconds: (map['rest_seconds'] as num?)?.toInt() ?? 60,
    );
  }
}

/// Recorded workout session stored in SQLite (`workout_sessions`).
class WorkoutSession {
  WorkoutSession({
    required this.id,
    this.userId = UserProfile.defaultUserId,
    String? workoutName,
    String? title,
    this.category = WorkoutPreference.strength,
    DateTime? startTime,
    DateTime? startedAt,
    DateTime? endTime,
    int? durationSeconds,
    int? durationMinutes,
    this.caloriesBurned = 0,
    int? totalSets,
    this.exerciseDetails = const [],
    List<String>? exercises,
    this.notes,
  }) : workoutName = workoutName ?? title ?? category.label,
       startTime = startTime ?? startedAt ?? DateTime.now(),
       durationSeconds = durationSeconds ?? ((durationMinutes ?? 0) * 60),
       endTime =
           endTime ??
           (startTime ?? startedAt ?? DateTime.now()).add(
             Duration(
               seconds: durationSeconds ?? ((durationMinutes ?? 0) * 60),
             ),
           ),
       _fallbackTotalSets = totalSets ?? 0,
       _legacyExerciseNames = exercises ?? const [];

  final String id;
  final String userId;
  final String workoutName;
  final WorkoutPreference category;
  final DateTime startTime;
  final DateTime endTime;
  final int durationSeconds;
  final int caloriesBurned;
  final List<WorkoutExercise> exerciseDetails;
  final String? notes;
  final int _fallbackTotalSets;
  final List<String> _legacyExerciseNames;

  String get title => workoutName;
  DateTime get startedAt => startTime;
  int get durationMinutes =>
      durationSeconds <= 0 ? 0 : (durationSeconds / 60).round();

  int get totalSets {
    if (exerciseDetails.isNotEmpty) {
      return exerciseDetails.fold(0, (sum, e) => sum + e.sets);
    }
    return _fallbackTotalSets;
  }

  int get totalReps =>
      exerciseDetails.fold(0, (sum, e) => sum + (e.sets * e.reps));

  double get totalVolume =>
      exerciseDetails.fold(0.0, (sum, e) => sum + e.volume);

  List<String> get exercises {
    if (exerciseDetails.isNotEmpty) {
      return exerciseDetails.map((e) => e.exerciseName).toList();
    }
    return _legacyExerciseNames;
  }

  WorkoutSession copyWith({List<WorkoutExercise>? exerciseDetails}) {
    return WorkoutSession(
      id: id,
      userId: userId,
      workoutName: workoutName,
      category: category,
      startTime: startTime,
      endTime: endTime,
      durationSeconds: durationSeconds,
      caloriesBurned: caloriesBurned,
      totalSets: _fallbackTotalSets,
      exerciseDetails: exerciseDetails ?? this.exerciseDetails,
      exercises: _legacyExerciseNames,
      notes: notes,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'workoutName': workoutName,
      'category': category.name,
      'startTime': startTime.toIso8601String(),
      'endTime': endTime.toIso8601String(),
      'durationSeconds': durationSeconds,
      'caloriesBurned': caloriesBurned,
      'totalSets': totalSets,
      'exerciseDetails': exerciseDetails.map((e) => e.toJson()).toList(),
      'exercises': exercises,
      'notes': notes,
    };
  }

  factory WorkoutSession.fromJson(Map<String, dynamic> json) {
    final durationSeconds =
        (json['durationSeconds'] as num?)?.toInt() ??
        (((json['durationMinutes'] as num?)?.toInt() ?? 0) * 60);
    final start =
        DateTime.tryParse(
          (json['startTime'] ?? json['startedAt']) as String? ?? '',
        ) ??
        DateTime.now();
    final end =
        DateTime.tryParse(json['endTime'] as String? ?? '') ??
        start.add(Duration(seconds: durationSeconds));

    final details = (json['exerciseDetails'] as List<dynamic>? ?? const [])
        .whereType<Map>()
        .map((m) => WorkoutExercise.fromJson(Map<String, dynamic>.from(m)))
        .toList();

    return WorkoutSession(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? UserProfile.defaultUserId,
      workoutName:
          (json['workoutName'] ?? json['title']) as String? ?? 'Latihan',
      category:
          WorkoutPreference.tryFromStorage(json['category'] as String? ?? '') ??
          WorkoutPreference.strength,
      startTime: start,
      endTime: end,
      durationSeconds: durationSeconds,
      caloriesBurned: (json['caloriesBurned'] as num?)?.toInt() ?? 0,
      totalSets: (json['totalSets'] as num?)?.toInt() ?? 0,
      exerciseDetails: details,
      exercises: (json['exercises'] as List<dynamic>? ?? const [])
          .whereType<String>()
          .toList(),
      notes: json['notes'] as String?,
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'user_id': userId,
      'workout_name': workoutName,
      'category': category.name,
      'start_time': startTime.toIso8601String(),
      'end_time': endTime.toIso8601String(),
      'duration_seconds': durationSeconds,
      'calories_burned': caloriesBurned,
      'total_sets': totalSets,
      'notes': notes,
    };
  }

  factory WorkoutSession.fromDbMap(
    Map<String, Object?> map, {
    List<WorkoutExercise> exerciseDetails = const [],
  }) {
    final start =
        DateTime.tryParse(map['start_time'] as String? ?? '') ?? DateTime.now();
    final durationSecs = (map['duration_seconds'] as num?)?.toInt() ?? 0;

    return WorkoutSession(
      id: map['id'] as String? ?? '',
      userId: map['user_id'] as String? ?? UserProfile.defaultUserId,
      workoutName: map['workout_name'] as String? ?? 'Latihan',
      category:
          WorkoutPreference.tryFromStorage(map['category'] as String? ?? '') ??
          WorkoutPreference.strength,
      startTime: start,
      endTime:
          DateTime.tryParse(map['end_time'] as String? ?? '') ??
          start.add(Duration(seconds: durationSecs)),
      durationSeconds: durationSecs,
      caloriesBurned: (map['calories_burned'] as num?)?.toInt() ?? 0,
      totalSets: (map['total_sets'] as num?)?.toInt() ?? 0,
      exerciseDetails: exerciseDetails,
      notes: map['notes'] as String?,
    );
  }
}

/// Unified activity item used in the combined recent activity feed.
class RecentActivityItem {
  const RecentActivityItem({
    required this.id,
    required this.type,
    required this.title,
    required this.subtitle,
    required this.durationMinutes,
    required this.caloriesBurned,
    required this.timestamp,
    this.distanceKm,
    this.totalSets,
  });

  factory RecentActivityItem.fromRunning(RunningSession run) {
    final pace = run.paceMinPerKm;
    final paceStr = pace == null ? '' : ' • ${pace.toStringAsFixed(1)} mnt/km';
    return RecentActivityItem(
      id: run.id,
      type: ActivityType.running,
      title: run.title,
      subtitle: '${run.distanceKm.toStringAsFixed(2)} km$paceStr',
      durationMinutes: run.durationMinutes,
      caloriesBurned: run.caloriesBurned,
      timestamp: run.startTime,
      distanceKm: run.distanceKm,
    );
  }

  factory RecentActivityItem.fromWorkout(WorkoutSession workout) {
    final setsPart = workout.totalSets > 0 ? ' • ${workout.totalSets} set' : '';
    return RecentActivityItem(
      id: workout.id,
      type: ActivityType.workout,
      title: workout.workoutName,
      subtitle: '${workout.category.label}$setsPart',
      durationMinutes: workout.durationMinutes,
      caloriesBurned: workout.caloriesBurned,
      timestamp: workout.startTime,
      totalSets: workout.totalSets,
    );
  }

  final String id;
  final ActivityType type;
  final String title;
  final String subtitle;
  final int durationMinutes;
  final int caloriesBurned;
  final DateTime timestamp;
  final double? distanceKm;
  final int? totalSets;
}

/// Aggregated metrics for today's logged activities.
class DailyActivitySummary {
  const DailyActivitySummary({
    required this.totalCaloriesBurned,
    required this.totalDurationMinutes,
    required this.totalRunningDistanceKm,
    required this.workoutSessionCount,
    required this.runningSessionCount,
  });

  static const empty = DailyActivitySummary(
    totalCaloriesBurned: 0,
    totalDurationMinutes: 0,
    totalRunningDistanceKm: 0,
    workoutSessionCount: 0,
    runningSessionCount: 0,
  );

  final int totalCaloriesBurned;
  final int totalDurationMinutes;
  final double totalRunningDistanceKm;
  final int workoutSessionCount;
  final int runningSessionCount;

  int get totalSessionCount => workoutSessionCount + runningSessionCount;
}
