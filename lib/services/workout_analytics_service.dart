import '../models/activity_record.dart';

/// Aggregated strength & workout analytics computed strictly from persisted sessions.
class WorkoutAnalyticsSummary {
  const WorkoutAnalyticsSummary({
    required this.totalSessions,
    required this.sessionsLast7Days,
    required this.totalSets,
    required this.totalReps,
    required this.totalVolumeKg,
    required this.totalDurationMinutes,
  });

  static const empty = WorkoutAnalyticsSummary(
    totalSessions: 0,
    sessionsLast7Days: 0,
    totalSets: 0,
    totalReps: 0,
    totalVolumeKg: 0.0,
    totalDurationMinutes: 0,
  );

  final int totalSessions;
  final int sessionsLast7Days;
  final int totalSets;
  final int totalReps;
  final double totalVolumeKg;
  final int totalDurationMinutes;

  int get averageDurationMinutes =>
      totalSessions == 0 ? 0 : (totalDurationMinutes / totalSessions).round();
}

/// Pure analytics service computing workout frequency, sets, reps, duration, and volume.
class WorkoutAnalyticsService {
  const WorkoutAnalyticsService();

  WorkoutAnalyticsSummary summarize(
    List<WorkoutSession> sessions, {
    DateTime? now,
  }) {
    if (sessions.isEmpty) return WorkoutAnalyticsSummary.empty;

    final reference = now ?? DateTime.now();
    final sevenDaysAgo = reference.subtract(const Duration(days: 7));

    var sets = 0;
    var reps = 0;
    var volume = 0.0;
    var durationSeconds = 0;
    var recentCount = 0;

    for (final session in sessions) {
      durationSeconds += session.durationSeconds;
      if (!session.startTime.isBefore(sevenDaysAgo)) {
        recentCount++;
      }

      if (session.exerciseDetails.isNotEmpty) {
        for (final ex in session.exerciseDetails) {
          sets += ex.sets;
          reps += ex.sets * ex.reps;
          volume += ex.volume; // sets * reps * weightKg
        }
      } else {
        sets += session.totalSets;
      }
    }

    return WorkoutAnalyticsSummary(
      totalSessions: sessions.length,
      sessionsLast7Days: recentCount,
      totalSets: sets,
      totalReps: reps,
      totalVolumeKg: volume,
      totalDurationMinutes: (durationSeconds / 60).round(),
    );
  }
}
