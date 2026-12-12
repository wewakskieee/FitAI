import 'package:fitai/data/fitai_database.dart';
import 'package:fitai/data/fitai_repository.dart';
import 'package:fitai/models/activity_record.dart';
import 'package:fitai/models/exercise_library.dart';
import 'package:fitai/models/fitness_goal.dart';
import 'package:fitai/providers/fitai_provider.dart';
import 'package:fitai/providers/rest_timer_controller.dart';
import 'package:fitai/screens/workout_screen.dart';
import 'package:fitai/services/workout_analytics_service.dart';
import 'package:fitai/theme/fitai_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  group('ExerciseLibrary', () {
    test('covers all 7 muscle groups with complete metadata', () {
      for (final group in MuscleGroup.values) {
        final items = ExerciseLibrary.filter(group: group);
        expect(
          items,
          isNotEmpty,
          reason: 'Missing exercises for ${group.name}',
        );
        for (final ex in items) {
          expect(ex.name, isNotEmpty);
          expect(ex.equipment, isNotEmpty);
          expect(ex.instructions, isNotEmpty);
        }
      }
      expect(MuscleGroup.values, hasLength(7));
    });
  });

  group('RestTimerController', () {
    test('supports duration change, Start, Pause, Resume, Reset', () async {
      final timer = RestTimerController(initialDurationSeconds: 60);
      expect(timer.state, RestTimerState.idle);
      expect(timer.formattedRemaining, '01:00');

      timer.setDurationSeconds(90);
      expect(timer.targetDurationSeconds, 90);
      expect(timer.formattedRemaining, '01:30');

      timer.start();
      expect(timer.state, RestTimerState.running);
      await Future<void>.delayed(const Duration(milliseconds: 1150));
      expect(timer.remainingSeconds, lessThan(90));

      final pausedAt = timer.remainingSeconds;
      timer.pause();
      expect(timer.state, RestTimerState.paused);
      await Future<void>.delayed(const Duration(milliseconds: 300));
      expect(timer.remainingSeconds, pausedAt);

      timer.resume();
      expect(timer.state, RestTimerState.running);

      timer.reset();
      expect(timer.state, RestTimerState.idle);
      expect(timer.remainingSeconds, 90);

      timer.dispose();
    });
  });

  group('WorkoutAnalyticsService', () {
    test(
      'computes sets, reps, volume, duration, and frequency from sessions',
      () {
        const service = WorkoutAnalyticsService();
        final now = DateTime(2026, 12, 12, 10, 0);

        final sessions = [
          WorkoutSession(
            id: 'w1',
            workoutName: 'Push Day',
            category: WorkoutPreference.strength,
            startTime: DateTime(2026, 12, 11, 8, 0),
            durationSeconds: 2400, // 40 min
            exerciseDetails: const [
              WorkoutExercise(
                id: 'e1',
                sessionId: 'w1',
                exerciseName: 'Barbell Bench Press',
                sets: 4,
                reps: 10,
                weightKg: 50,
              ),
              WorkoutExercise(
                id: 'e2',
                sessionId: 'w1',
                exerciseName: 'Overhead Dumbbell Press',
                sets: 3,
                reps: 12,
                weightKg: 15,
              ),
            ],
          ),
          WorkoutSession(
            id: 'w2',
            workoutName: 'Leg Day',
            category: WorkoutPreference.strength,
            startTime: DateTime(2026, 11, 20, 8, 0), // >7 days ago
            durationSeconds: 1800, // 30 min
            exerciseDetails: const [
              WorkoutExercise(
                id: 'e3',
                sessionId: 'w2',
                exerciseName: 'Barbell Back Squat',
                sets: 4,
                reps: 8,
                weightKg: 60,
              ),
            ],
          ),
        ];

        final summary = service.summarize(sessions, now: now);
        expect(summary.totalSessions, 2);
        expect(summary.sessionsLast7Days, 1);
        expect(summary.totalSets, 11); // 4 + 3 + 4
        expect(summary.totalReps, 4 * 10 + 3 * 12 + 4 * 8); // 108
        // (4*10*50) + (3*12*15) + (4*8*60) = 2000 + 540 + 1920 = 4460
        expect(summary.totalVolumeKg, 4460.0);
        expect(summary.totalDurationMinutes, 70);
        expect(summary.averageDurationMinutes, 35);
      },
    );
  });

  testWidgets(
    'WorkoutScreen library pick, rest timer, save, history detail, and delete work end-to-end',
    (tester) async {
      final repo = FitAiRepository(database: InMemoryFitAiDatabase());
      final provider = FitAiProvider(
        repository: repo,
        nowProvider: () => DateTime(2026, 12, 12, 10, 0),
      );
      await provider.load();

      await tester.pumpWidget(
        FitAiScope(
          provider: provider,
          child: MaterialApp(
            theme: FitAiTheme.darkTheme,
            home: const WorkoutScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Switch to Pustaka tab and add an exercise.
      await tester.tap(find.text('Pustaka'));
      await tester.pumpAndSettle();

      expect(find.text('Barbell Bench Press'), findsOneWidget);
      await tester.tap(find.text('Tambahkan ke Sesi').first);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('confirm_add_exercise_button')));
      await tester.pumpAndSettle();

      // Back on Sesi tab with exercise added (4*8*40 = 1280 kg).
      await tester.ensureVisible(find.text('Barbell Bench Press'));
      expect(find.text('Barbell Bench Press'), findsOneWidget);
      expect(find.textContaining('Volume 1280 kg'), findsOneWidget);

      // 2. Test Rest Timer controls.
      await tester.ensureVisible(find.byKey(const Key('rest_start_button')));
      await tester.tap(find.byKey(const Key('rest_start_button')));
      await tester.pump();
      expect(find.byKey(const Key('rest_pause_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('rest_pause_button')));
      await tester.pump();
      expect(find.byKey(const Key('rest_resume_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('rest_reset_button')));
      await tester.pump();
      expect(find.byKey(const Key('rest_start_button')), findsOneWidget);

      // 3. Save workout session.
      await tester.ensureVisible(find.byKey(const Key('save_workout_button')));
      await tester.tap(find.byKey(const Key('save_workout_button')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(provider.workoutSessions, hasLength(1));
      expect(provider.workoutSessions.first.totalVolume, 1280.0);

      // 4. Open Riwayat tab, inspect detail sheet, and delete session.
      await tester.tap(find.text('Riwayat'));
      await tester.pumpAndSettle();

      expect(find.text('1280 kg'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('Sesi Latihan Beban'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sesi Latihan Beban'));
      await tester.pumpAndSettle();

      expect(find.text('Rincian Gerakan (1)'), findsOneWidget);
      await tester.ensureVisible(
        find.byKey(const Key('delete_workout_detail_button')),
      );
      await tester.tap(find.byKey(const Key('delete_workout_detail_button')));
      await tester.pumpAndSettle();

      expect(provider.workoutSessions, isEmpty);
    },
  );
}
