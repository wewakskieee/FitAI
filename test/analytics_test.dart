import 'package:fitai/data/fitai_database.dart';
import 'package:fitai/data/fitai_repository.dart';
import 'package:fitai/models/activity_record.dart';
import 'package:fitai/models/fitness_goal.dart';
import 'package:fitai/models/food_entry.dart';
import 'package:fitai/models/user_profile.dart';
import 'package:fitai/providers/fitai_provider.dart';
import 'package:fitai/screens/analytics_screen.dart';
import 'package:fitai/services/energy_calculator.dart';
import 'package:fitai/services/progress_analytics_service.dart';
import 'package:fitai/theme/fitai_theme.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('ProgressAnalyticsService', () {
    test(
      'returns hasAnyData=false when no records exist in selected date range',
      () {
        const service = ProgressAnalyticsService();
        final report = service.generate(
          runningSessions: const [],
          workoutSessions: const [],
          foodEntries: const [],
          profile: null,
          estimate: null,
          startDate: DateTime(2026, 12, 6),
          endDate: DateTime(2026, 12, 12),
        );

        expect(report.hasAnyData, isFalse);
        expect(report.totalRunningKm, 0);
        expect(report.workoutFrequency, 0);
        expect(report.totalWorkoutVolumeKg, 0);
        expect(report.averageDailyCaloriesConsumed, 0);
        expect(report.buckets, hasLength(7));
      },
    );

    test('computes all metrics, distance change, and insights from database records', () {
      const service = ProgressAnalyticsService();
      final profile = UserProfile(
        name: 'Raka',
        age: 27,
        heightCm: 175,
        weightKg: 70,
        fitnessGoal: FitnessGoal.improveEndurance,
        activityLevel: ActivityLevel.moderatelyActive,
        targetWeightKg: 69,
        workoutPreferences: const [WorkoutPreference.running],
        updatedAt: DateTime(2026, 12, 12),
      );
      final estimate = const EnergyCalculator().calculate(profile);

      final runs = [
        RunningSession(
          id: 'r1',
          title: 'Lari Awal',
          distanceKm: 3.0,
          durationMinutes: 20,
          caloriesBurned: 210,
          startedAt: DateTime(2026, 12, 7, 7, 0),
        ),
        RunningSession(
          id: 'r2',
          title: 'Lari Akhir',
          distanceKm: 5.5,
          durationMinutes: 35,
          caloriesBurned: 380,
          startedAt: DateTime(2026, 12, 11, 7, 0),
        ),
      ];

      final workouts = [
        WorkoutSession(
          id: 'w1',
          workoutName: 'Full Body',
          category: WorkoutPreference.strength,
          durationSeconds: 2400,
          startTime: DateTime(2026, 12, 10, 18, 0),
          exerciseDetails: const [
            WorkoutExercise(
              id: 'e1',
              sessionId: 'w1',
              exerciseName: 'Squat',
              sets: 4,
              reps: 10,
              weightKg: 50,
            ),
          ],
        ),
      ];

      final foods = [
        FoodEntry(
          id: 'f1',
          foodName: 'Nasi Ayam',
          servingSize: '1 porsi',
          mealCategory: MealType.lunch,
          calories: 600,
          protein: 45,
          carbohydrates: 65,
          fat: 14,
          consumedAt: DateTime(2026, 12, 12, 12, 0),
        ),
      ];

      final report = service.generate(
        runningSessions: runs,
        workoutSessions: workouts,
        foodEntries: foods,
        profile: profile,
        estimate: estimate,
        startDate: DateTime(2026, 12, 6),
        endDate: DateTime(2026, 12, 12),
      );

      expect(report.hasAnyData, isTrue);
      expect(report.totalRunningKm, closeTo(8.5, 0.01));
      expect(report.totalRunningMinutes, 55);
      expect(report.workoutFrequency, 1);
      expect(report.totalWorkoutVolumeKg, 2000.0);
      expect(report.averageDailyCaloriesConsumed, 600);
      expect(report.averageDailyProteinGrams, 45.0);
      expect(report.activeDaysCount, 3);
      expect(
        report.insights.mostConsistentActivity,
        contains('Lari paling konsisten'),
      );
      expect(report.insights.distanceChange, contains('+2.50 km'));
    });
  });

  testWidgets(
    'AnalyticsScreen shows EmptyState when empty and fl_chart graphs when data exists',
    (tester) async {
      final repo = FitAiRepository(database: InMemoryFitAiDatabase());
      final provider = FitAiProvider(
        repository: repo,
        nowProvider: () => DateTime(2026, 12, 12, 14, 0),
      );
      await provider.load();

      await tester.pumpWidget(
        FitAiScope(
          provider: provider,
          child: MaterialApp(
            theme: FitAiTheme.darkTheme,
            home: const AnalyticsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Empty state shown instead of dummy charts.
      expect(
        find.text('Belum ada data analitik pada periode ini'),
        findsOneWidget,
      );
      expect(find.byType(LineChart), findsNothing);
      expect(find.byType(BarChart), findsNothing);

      // Insert real data into provider and verify charts & insights render.
      await provider.addRunningSession(
        title: 'Lari Sore',
        distanceKm: 4.2,
        durationMinutes: 26,
        caloriesBurned: 290,
        startedAt: DateTime(2026, 12, 12, 9, 0),
      );
      await provider.addWorkoutSession(
        title: 'Push Day',
        category: WorkoutPreference.strength,
        durationMinutes: 35,
        caloriesBurned: 190,
        totalSets: 4,
        startedAt: DateTime(2026, 12, 11, 17, 0),
        exerciseDetails: const [
          WorkoutExercise(
            id: 'ex1',
            sessionId: 'wrk_test',
            exerciseName: 'Bench Press',
            sets: 4,
            reps: 10,
            weightKg: 40,
          ),
        ],
      );
      await provider.addFoodEntry(
        name: 'Ayam & Nasi',
        mealType: MealType.lunch,
        calories: 550,
        proteinGrams: 40,
        carbsGrams: 55,
        fatGrams: 12,
        loggedAt: DateTime(2026, 12, 12, 12, 30),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byType(LineChart),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(LineChart), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byType(BarChart),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.byType(BarChart), findsOneWidget);

      // Switch bar chart mode & date filter.
      await tester.tap(find.text('Volume Latihan (kg)'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Ringkasan Insight Periode Ini'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Ringkasan Insight Periode Ini'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('analytics_filter_last30Days')),
        -300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.byKey(const Key('analytics_filter_last30Days')));
      await tester.pumpAndSettle();
      expect(find.textContaining('(30 hari)'), findsOneWidget);
    },
  );
}
