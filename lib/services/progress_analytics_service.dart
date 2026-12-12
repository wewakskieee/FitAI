import 'dart:math' as math;

import '../models/activity_record.dart';
import '../models/energy_estimate.dart';
import '../models/food_entry.dart';
import '../models/user_profile.dart';
import 'date_formatter.dart';

/// Date filter presets supported on the Progress Analytics screen.
enum AnalyticsRangePreset {
  last7Days(label: '7 Hari', days: 7),
  last30Days(label: '30 Hari', days: 30),
  last90Days(label: '90 Hari', days: 90),
  custom(label: 'Kustom', days: 0);

  const AnalyticsRangePreset({required this.label, required this.days});

  final String label;
  final int days;
}

/// Aggregated bucket used to plot LineChart, BarChart, and Progress metrics.
class AnalyticsTimeBucket {
  const AnalyticsTimeBucket({
    required this.start,
    required this.end,
    required this.label,
    required this.runningDistanceKm,
    required this.runningDurationMinutes,
    required this.workoutCount,
    required this.workoutVolumeKg,
    required this.caloriesConsumed,
    required this.proteinGrams,
    required this.activeMinutes,
  });

  final DateTime start;
  final DateTime end;
  final String label;
  final double runningDistanceKm;
  final int runningDurationMinutes;
  final int workoutCount;
  final double workoutVolumeKg;
  final int caloriesConsumed;
  final double proteinGrams;
  final int activeMinutes;
}

/// Factual, non-medical summary insights derived strictly from database records.
class ProgressInsights {
  const ProgressInsights({
    required this.mostConsistentActivity,
    required this.distanceChange,
    required this.workoutFrequency,
    required this.nutritionTrend,
    required this.targetAchieved,
  });

  final String mostConsistentActivity;
  final String distanceChange;
  final String workoutFrequency;
  final String nutritionTrend;
  final String targetAchieved;
}

/// Complete analytics report consumed by [AnalyticsScreen].
class ProgressAnalyticsReport {
  const ProgressAnalyticsReport({
    required this.startDate,
    required this.endDate,
    required this.dayCount,
    required this.hasAnyData,
    required this.totalRunningKm,
    required this.totalRunningMinutes,
    required this.averagePaceMinPerKm,
    required this.workoutFrequency,
    required this.totalWorkoutVolumeKg,
    required this.totalCaloriesConsumed,
    required this.averageDailyCaloriesConsumed,
    required this.totalProteinGrams,
    required this.averageDailyProteinGrams,
    required this.activeDaysCount,
    required this.activityGoalProgress,
    required this.nutritionGoalProgress,
    required this.buckets,
    required this.insights,
  });

  final DateTime startDate;
  final DateTime endDate;
  final int dayCount;
  final bool hasAnyData;

  final double totalRunningKm;
  final int totalRunningMinutes;
  final double? averagePaceMinPerKm;
  final int workoutFrequency;
  final double totalWorkoutVolumeKg;
  final int totalCaloriesConsumed;
  final int averageDailyCaloriesConsumed;
  final double totalProteinGrams;
  final double averageDailyProteinGrams;
  final int activeDaysCount;

  /// Progress (0.0..1.0) against target active minutes and calorie target across logged days.
  final double activityGoalProgress;
  final double nutritionGoalProgress;

  final List<AnalyticsTimeBucket> buckets;
  final ProgressInsights insights;
}

/// Pure analytics engine reading only persisted user records (zero dummy data).
class ProgressAnalyticsService {
  const ProgressAnalyticsService();

  ProgressAnalyticsReport generate({
    required List<RunningSession> runningSessions,
    required List<WorkoutSession> workoutSessions,
    required List<FoodEntry> foodEntries,
    required UserProfile? profile,
    required EnergyCalculationResult? estimate,
    required DateTime startDate,
    required DateTime endDate,
  }) {
    final normStart = DateTime(startDate.year, startDate.month, startDate.day);
    final normEnd = DateTime(
      endDate.year,
      endDate.month,
      endDate.day,
      23,
      59,
      59,
      999,
    );
    final dayCount = math.max(
      1,
      DateTime(
            endDate.year,
            endDate.month,
            endDate.day,
          ).difference(normStart).inDays +
          1,
    );

    final runs = runningSessions
        .where((r) => !_isOutside(r.startTime, normStart, normEnd))
        .toList();
    final workouts = workoutSessions
        .where((w) => !_isOutside(w.startTime, normStart, normEnd))
        .toList();
    final foods = foodEntries
        .where((f) => !_isOutside(f.consumedAt, normStart, normEnd))
        .toList();

    final hasAnyData =
        runs.isNotEmpty || workouts.isNotEmpty || foods.isNotEmpty;

    final totalRunKm = runs.fold<double>(0.0, (s, r) => s + r.distanceKm);
    final totalRunSecs = runs.fold<int>(0, (s, r) => s + r.durationSeconds);
    final totalRunMinutes = (totalRunSecs / 60).round();
    final avgPace = totalRunKm > 0 && totalRunSecs > 0
        ? (totalRunSecs / 60.0) / totalRunKm
        : null;

    final workoutFrequency = workouts.length;
    final totalWorkoutVolume = workouts.fold<double>(
      0.0,
      (s, w) => s + w.totalVolume,
    );

    final totalCalories = foods.fold<int>(0, (s, f) => s + f.calories);
    final totalProtein = foods.fold<double>(0.0, (s, f) => s + f.protein);

    // Distinct days with food logged so averages reflect actual logged days.
    final foodDays = <String>{};
    for (final f in foods) {
      foodDays.add(_dayKey(f.consumedAt));
    }
    final avgDailyCalories = foodDays.isEmpty
        ? 0
        : (totalCalories / foodDays.length).round();
    final avgDailyProtein = foodDays.isEmpty
        ? 0.0
        : totalProtein / foodDays.length;

    // Active days & target completion tracking.
    final activeMinutesByDay = <String, int>{};
    final caloriesByDay = <String, int>{};

    for (final r in runs) {
      final key = _dayKey(r.startTime);
      activeMinutesByDay[key] =
          (activeMinutesByDay[key] ?? 0) + r.durationMinutes;
    }
    for (final w in workouts) {
      final key = _dayKey(w.startTime);
      activeMinutesByDay[key] =
          (activeMinutesByDay[key] ?? 0) + w.durationMinutes;
    }
    for (final f in foods) {
      final key = _dayKey(f.consumedAt);
      caloriesByDay[key] = (caloriesByDay[key] ?? 0) + f.calories;
    }

    final activeDaysCount = activeMinutesByDay.length;

    final dailyActiveTarget = estimate?.dailyActiveMinutesTarget ?? 30;
    final totalActiveMinutes = activeMinutesByDay.values.fold<int>(
      0,
      (s, m) => s + m,
    );
    final daysMeetingActivityTarget = activeMinutesByDay.values
        .where((m) => m >= dailyActiveTarget)
        .length;

    final activityProgress = hasAnyData && dailyActiveTarget > 0
        ? (totalActiveMinutes / (dailyActiveTarget * dayCount)).clamp(0.0, 1.0)
        : 0.0;

    final nutritionProgress =
        (estimate != null &&
            estimate.targetCaloriesKcal > 0 &&
            foodDays.isNotEmpty)
        ? (avgDailyCalories / estimate.targetCaloriesKcal).clamp(0.0, 1.0)
        : 0.0;

    final buckets = _buildBuckets(
      start: normStart,
      dayCount: dayCount,
      runs: runs,
      workouts: workouts,
      foods: foods,
    );

    final insights = _buildInsights(
      runs: runs,
      workouts: workouts,
      foods: foods,
      foodDaysCount: foodDays.length,
      dayCount: dayCount,
      normStart: normStart,
      totalRunKm: totalRunKm,
      avgDailyCalories: avgDailyCalories,
      avgDailyProtein: avgDailyProtein,
      daysMeetingActivityTarget: daysMeetingActivityTarget,
      dailyActiveTarget: dailyActiveTarget,
      estimate: estimate,
    );

    return ProgressAnalyticsReport(
      startDate: normStart,
      endDate: normEnd,
      dayCount: dayCount,
      hasAnyData: hasAnyData,
      totalRunningKm: totalRunKm,
      totalRunningMinutes: totalRunMinutes,
      averagePaceMinPerKm: avgPace,
      workoutFrequency: workoutFrequency,
      totalWorkoutVolumeKg: totalWorkoutVolume,
      totalCaloriesConsumed: totalCalories,
      averageDailyCaloriesConsumed: avgDailyCalories,
      totalProteinGrams: totalProtein,
      averageDailyProteinGrams: avgDailyProtein,
      activeDaysCount: activeDaysCount,
      activityGoalProgress: activityProgress,
      nutritionGoalProgress: nutritionProgress,
      buckets: buckets,
      insights: insights,
    );
  }

  bool _isOutside(DateTime dt, DateTime start, DateTime end) {
    final local = dt.isUtc ? dt.toLocal() : dt;
    return local.isBefore(start) || local.isAfter(end);
  }

  String _dayKey(DateTime dt) {
    final local = dt.isUtc ? dt.toLocal() : dt;
    return '${local.year}-${local.month}-${local.day}';
  }

  List<AnalyticsTimeBucket> _buildBuckets({
    required DateTime start,
    required int dayCount,
    required List<RunningSession> runs,
    required List<WorkoutSession> workouts,
    required List<FoodEntry> foods,
  }) {
    // Group into daily buckets for <=14 days, or ~7-10 evenly spaced buckets for 30/90d.
    final bucketSpanDays = dayCount <= 14 ? 1 : (dayCount <= 35 ? 5 : 15);
    final buckets = <AnalyticsTimeBucket>[];

    for (var offset = 0; offset < dayCount; offset += bucketSpanDays) {
      final bStart = start.add(Duration(days: offset));
      final span = math.min(bucketSpanDays, dayCount - offset);
      final bEndDay = bStart.add(Duration(days: span - 1));
      final bEnd = DateTime(
        bEndDay.year,
        bEndDay.month,
        bEndDay.day,
        23,
        59,
        59,
        999,
      );

      var runKm = 0.0;
      var runSecs = 0;
      var wrkCount = 0;
      var wrkVol = 0.0;
      var wrkSecs = 0;
      var cal = 0;
      var prot = 0.0;

      for (final r in runs) {
        if (!_isOutside(r.startTime, bStart, bEnd)) {
          runKm += r.distanceKm;
          runSecs += r.durationSeconds;
        }
      }
      for (final w in workouts) {
        if (!_isOutside(w.startTime, bStart, bEnd)) {
          wrkCount++;
          wrkVol += w.totalVolume;
          wrkSecs += w.durationSeconds;
        }
      }
      for (final f in foods) {
        if (!_isOutside(f.consumedAt, bStart, bEnd)) {
          cal += f.calories;
          prot += f.protein;
        }
      }

      final label = '${bStart.day}/${bStart.month}';
      buckets.add(
        AnalyticsTimeBucket(
          start: bStart,
          end: bEnd,
          label: label,
          runningDistanceKm: runKm,
          runningDurationMinutes: (runSecs / 60).round(),
          workoutCount: wrkCount,
          workoutVolumeKg: wrkVol,
          caloriesConsumed: cal,
          proteinGrams: prot,
          activeMinutes: ((runSecs + wrkSecs) / 60).round(),
        ),
      );
    }
    return buckets;
  }

  ProgressInsights _buildInsights({
    required List<RunningSession> runs,
    required List<WorkoutSession> workouts,
    required List<FoodEntry> foods,
    required int foodDaysCount,
    required int dayCount,
    required DateTime normStart,
    required double totalRunKm,
    required int avgDailyCalories,
    required double avgDailyProtein,
    required int daysMeetingActivityTarget,
    required int dailyActiveTarget,
    required EnergyCalculationResult? estimate,
  }) {
    // 1. Most consistent activity.
    final String mostConsistent;
    if (runs.isEmpty && workouts.isEmpty) {
      mostConsistent =
          'Belum ada aktivitas lari atau latihan pada periode ini.';
    } else if (runs.length > workouts.length) {
      mostConsistent =
          'Lari paling konsisten (${runs.length} sesi lari vs ${workouts.length} sesi latihan).';
    } else if (workouts.length > runs.length) {
      mostConsistent =
          'Latihan kekuatan paling konsisten (${workouts.length} sesi latihan vs ${runs.length} sesi lari).';
    } else {
      mostConsistent =
          'Seimbang antara lari dan latihan (${runs.length} sesi masing-masing).';
    }

    // 2. Distance change (second half vs first half of range).
    final String distanceChange;
    if (runs.isEmpty) {
      distanceChange = 'Belum ada catatan lari pada periode ini.';
    } else if (dayCount < 2) {
      distanceChange =
          'Total jarak tercatat ${totalRunKm.toStringAsFixed(2)} km.';
    } else {
      final mid = normStart.add(Duration(days: dayCount ~/ 2));
      var firstHalfKm = 0.0;
      var secondHalfKm = 0.0;
      for (final r in runs) {
        final local = r.startTime.isUtc ? r.startTime.toLocal() : r.startTime;
        if (local.isBefore(mid)) {
          firstHalfKm += r.distanceKm;
        } else {
          secondHalfKm += r.distanceKm;
        }
      }
      final diff = secondHalfKm - firstHalfKm;
      if (firstHalfKm == 0 && secondHalfKm > 0) {
        distanceChange =
            'Jarak lari terkumpul ${secondHalfKm.toStringAsFixed(2)} km di paruh akhir periode.';
      } else {
        final sign = diff >= 0 ? '+' : '';
        distanceChange =
            'Perubahan jarak paruh akhir vs awal: $sign${diff.toStringAsFixed(2)} km.';
      }
    }

    // 3. Workout frequency.
    final weeklyRate = (workouts.length / math.max(1, dayCount / 7.0));
    final workoutFreqText = workouts.isEmpty
        ? 'Belum ada sesi latihan kekuatan tercatat dalam $dayCount hari.'
        : '${workouts.length} sesi dalam $dayCount hari (~${weeklyRate.toStringAsFixed(1)} sesi/minggu).';

    // 4. Nutrition trend.
    final String nutritionTrend;
    if (foods.isEmpty) {
      nutritionTrend = 'Belum ada catatan makanan pada periode ini.';
    } else if (estimate != null) {
      nutritionTrend =
          'Rata-rata asupan $avgDailyCalories kkal/hari & ${avgDailyProtein.toStringAsFixed(1)} g protein (pada $foodDaysCount hari tercatat) vs target estimasi ${estimate.targetCaloriesKcal} kkal.';
    } else {
      nutritionTrend =
          'Rata-rata asupan $avgDailyCalories kkal/hari & ${avgDailyProtein.toStringAsFixed(1)} g protein pada $foodDaysCount hari tercatat.';
    }

    // 5. Targets achieved.
    final targetAchievedText =
        '$daysMeetingActivityTarget dari $dayCount hari mencapai target durasi aktif ($dailyActiveTarget mnt/hari). '
        'Ringkasan ini hanya mencerminkan catatan aktivitas & makanan, bukan perubahan kondisi medis.';

    return ProgressInsights(
      mostConsistentActivity: mostConsistent,
      distanceChange: distanceChange,
      workoutFrequency: workoutFreqText,
      nutritionTrend: nutritionTrend,
      targetAchieved: targetAchievedText,
    );
  }

  /// Helper formatting range summary label.
  static String formatRangeLabel(DateTime start, DateTime end) {
    return '${DateFormatter.formatFullDate(start)} – ${DateFormatter.formatFullDate(end)}';
  }
}
