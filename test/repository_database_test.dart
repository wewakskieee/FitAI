import 'dart:io';

import 'package:fitai/data/database_exception.dart';
import 'package:fitai/data/fitai_database_helper.dart';
import 'package:fitai/data/fitai_repository.dart';
import 'package:fitai/models/activity_record.dart';
import 'package:fitai/models/ai_message.dart';
import 'package:fitai/models/fitness_goal.dart';
import 'package:fitai/models/fitness_goal_record.dart';
import 'package:fitai/models/food_entry.dart';
import 'package:fitai/models/user_profile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory tempDir;
  late String dbPath;

  setUpAll(() {
    sqfliteFfiInit();
  });

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('fitai_sqlite_test_');
    dbPath = '${tempDir.path}${Platform.pathSeparator}fitai_test.db';
  });

  tearDown(() async {
    if (await tempDir.exists()) {
      try {
        await tempDir.delete(recursive: true);
      } catch (_) {}
    }
  });

  test('SQLite persists all 7 entities across close/reopen and supports CRUD + CASCADE', () async {
    final helper1 = FitAiDatabaseHelper(
      dbPath: dbPath,
      databaseFactory: databaseFactoryFfi,
    );
    final repo1 = FitAiRepository(database: helper1);

    expect(await repo1.getProfile(), isNull);
    expect(await repo1.getRunningSessions(), isEmpty);
    expect(await repo1.getWorkoutSessions(), isEmpty);
    expect(await repo1.getFoodEntries(), isEmpty);

    // 1. Save profile (also creates active FitnessGoalRecord in transaction).
    await repo1.saveProfile(
      UserProfile(
        name: 'Sinta Dewi',
        age: 26,
        heightCm: 162,
        weightKg: 58,
        gender: Gender.female,
        fitnessGoal: FitnessGoal.weightLoss,
        activityLevel: ActivityLevel.lightlyActive,
        targetWeightKg: 54,
        workoutPreferences: const [
          WorkoutPreference.running,
          WorkoutPreference.yoga,
        ],
        updatedAt: DateTime(2026, 12, 12, 8, 0),
      ),
    );

    // 2. Insert running session with routeData.
    await repo1.addRunningSession(
      RunningSession(
        id: 'run_1',
        title: 'Lari Pagi',
        distanceMeters: 4500,
        durationSeconds: 1680,
        caloriesBurned: 270,
        startTime: DateTime(2026, 12, 12, 6, 30),
        routeData: [
          RoutePoint(
            latitude: -6.2,
            longitude: 106.8,
            timestamp: DateTime(2026, 12, 12, 6, 30),
            accuracyMeters: 5.0,
          ),
        ],
      ),
    );

    // 3. Insert workout session with relational WorkoutExercise children in transaction.
    await repo1.addWorkoutSession(
      WorkoutSession(
        id: 'wrk_1',
        workoutName: 'Latihan Kekuatan Atas',
        category: WorkoutPreference.strength,
        durationSeconds: 1500,
        caloriesBurned: 160,
        startTime: DateTime(2026, 12, 12, 7, 15),
        exerciseDetails: const [
          WorkoutExercise(
            id: 'ex_1',
            sessionId: 'wrk_1',
            exerciseName: 'Bench Press',
            sets: 4,
            reps: 10,
            weightKg: 40,
            restSeconds: 90,
          ),
          WorkoutExercise(
            id: 'ex_2',
            sessionId: 'wrk_1',
            exerciseName: 'Dumbbell Row',
            sets: 3,
            reps: 12,
            weightKg: 16,
            restSeconds: 60,
          ),
        ],
      ),
    );

    // 4. Insert & update food entry.
    final food = FoodEntry(
      id: 'food_1',
      foodName: 'Oatmeal Pisang',
      servingSize: '1 mangkuk',
      mealCategory: MealType.breakfast,
      calories: 350,
      protein: 14,
      carbohydrates: 55,
      fat: 8,
      consumedAt: DateTime(2026, 12, 12, 8, 10),
    );
    await repo1.addFoodEntry(food);
    await repo1.updateFoodEntry(
      food.copyWith(calories: 390, servingSize: '1.5 mangkuk'),
    );

    // 5. Insert AI conversation message.
    await repo1.addAiMessage(
      AiConversationMessage(
        id: 'ai_1',
        role: AiMessageRole.user,
        message: 'Evaluasi latihan hari ini',
        createdAt: DateTime(2026, 12, 12, 9, 0),
      ),
    );

    await repo1.close();

    // Reopen SQLite file with a brand new helper/repository.
    final helper2 = FitAiDatabaseHelper(
      dbPath: dbPath,
      databaseFactory: databaseFactoryFfi,
    );
    final repo2 = FitAiRepository(database: helper2);

    final loadedProfile = await repo2.getProfile();
    expect(loadedProfile, isNotNull);
    expect(loadedProfile!.name, 'Sinta Dewi');
    expect(loadedProfile.currentWeight, 58);

    final goals = await repo2.getFitnessGoals();
    expect(goals, hasLength(1));
    expect(goals.first.status, GoalStatus.active);
    expect(goals.first.targetValue, 54);

    final runs = await repo2.getRunningSessions();
    expect(runs, hasLength(1));
    expect(runs.first.distanceKm, 4.5);
    expect(runs.first.routeData, hasLength(1));

    final workouts = await repo2.getWorkoutSessions();
    expect(workouts, hasLength(1));
    expect(workouts.first.exerciseDetails, hasLength(2));
    expect(workouts.first.totalSets, 7);
    expect(workouts.first.totalVolume, 4 * 10 * 40 + 3 * 12 * 16);

    final foods = await repo2.getFoodEntries();
    expect(foods, hasLength(1));
    expect(foods.first.calories, 390);
    expect(foods.first.servingSize, '1.5 mangkuk');

    final aiMsgs = await repo2.getAiMessages();
    expect(aiMsgs, hasLength(1));
    expect(aiMsgs.first.message, 'Evaluasi latihan hari ini');

    // Goal update archives previous FitnessGoalRecord and creates new active one.
    await repo2.updateFitnessGoal(
      FitnessGoal.improveEndurance,
      targetWeightKg: 55,
      updatedAt: DateTime(2026, 12, 12, 10, 0),
    );
    final goalsAfterUpdate = await repo2.getFitnessGoals();
    expect(goalsAfterUpdate, hasLength(2));
    expect(
      goalsAfterUpdate.where((g) => g.status == GoalStatus.active),
      hasLength(1),
    );
    expect(
      goalsAfterUpdate.where((g) => g.status == GoalStatus.archived),
      hasLength(1),
    );

    // Deleting workout cascades to workout_exercises table.
    await repo2.deleteWorkoutSession('wrk_1');
    final rawDb = await helper2.database;
    final orphanExercises = await rawDb.query(
      'workout_exercises',
      where: 'session_id = ?',
      whereArgs: ['wrk_1'],
    );
    expect(orphanExercises, isEmpty);

    await repo2.close();
  });

  test(
    'SQLite migrates cleanly from v1 to v2 while preserving existing data',
    () async {
      // Seed a v1 database first.
      final v1Db = await databaseFactoryFfi.openDatabase(
        dbPath,
        options: sqflite.OpenDatabaseOptions(
          version: 1,
          onCreate: (db, version) async {
            await FitAiDatabaseHelper.createV1Schema(db);
          },
        ),
      );

      await v1Db.insert('users', {
        'id': 'default_user',
        'name': 'Andi V1',
        'age': 30,
        'height': 170.0,
        'current_weight': 68.0,
        'target_weight': 65.0,
        'gender': 'male',
        'fitness_goal': 'maintainFitness',
        'activity_level': 'moderatelyActive',
        'workout_preferences': '["running"]',
        'avatar_color_index': 1,
        'updated_at': DateTime(2026, 12, 10).toIso8601String(),
      });
      await v1Db.insert('food_entries', {
        'id': 'food_v1',
        'user_id': 'default_user',
        'food_name': 'Nasi Goreng',
        'calories': 500,
        'protein': 15.0,
        'carbohydrates': 65.0,
        'fat': 18.0,
        'meal_category': 'lunch',
        'consumed_at': DateTime(2026, 12, 10, 12, 0).toIso8601String(),
      });
      await v1Db.close();

      // Open with FitAiDatabaseHelper (version 2) to trigger onUpgrade.
      final helper = FitAiDatabaseHelper(
        dbPath: dbPath,
        databaseFactory: databaseFactoryFfi,
      );
      final repo = FitAiRepository(database: helper);

      final migratedProfile = await repo.getProfile();
      expect(migratedProfile, isNotNull);
      expect(migratedProfile!.name, 'Andi V1');

      final migratedFoods = await repo.getFoodEntries();
      expect(migratedFoods, hasLength(1));
      expect(migratedFoods.first.foodName, 'Nasi Goreng');
      expect(migratedFoods.first.servingSize, '1 porsi');

      // New v2 tables are operational.
      await repo.addAiMessage(
        AiConversationMessage(
          id: 'ai_v2',
          role: AiMessageRole.assistant,
          message: 'Migrasi berhasil',
          createdAt: DateTime(2026, 12, 12),
        ),
      );
      expect(await repo.getAiMessages(), hasLength(1));

      await repo.close();
    },
  );

  test(
    'Repository rejects invalid inputs with FitAiValidationException',
    () async {
      final helper = FitAiDatabaseHelper(
        dbPath: sqflite.inMemoryDatabasePath,
        databaseFactory: databaseFactoryFfi,
      );
      final repo = FitAiRepository(database: helper);

      await expectLater(
        () => repo.saveProfile(
          UserProfile(
            name: '   ',
            age: 25,
            heightCm: 170,
            weightKg: 65,
            fitnessGoal: FitnessGoal.generalFitness,
            activityLevel: ActivityLevel.moderatelyActive,
            targetWeightKg: 65,
            workoutPreferences: const [],
            updatedAt: DateTime(2026, 12, 12),
          ),
        ),
        throwsA(isA<FitAiValidationException>()),
      );

      await expectLater(
        () => repo.addFoodEntry(
          FoodEntry(
            id: 'f_bad',
            foodName: 'Test',
            calories: -50,
            consumedAt: DateTime(2026, 12, 12),
          ),
        ),
        throwsA(isA<FitAiValidationException>()),
      );

      await expectLater(
        () => repo.addRunningSession(
          RunningSession(
            id: 'r_bad',
            title: 'Lari',
            distanceMeters: -100,
            durationSeconds: 600,
            caloriesBurned: 50,
          ),
        ),
        throwsA(isA<FitAiValidationException>()),
      );

      await repo.close();
    },
  );
}
