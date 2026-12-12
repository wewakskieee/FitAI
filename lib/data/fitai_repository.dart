import '../models/activity_record.dart';
import '../models/ai_message.dart';
import '../models/fitness_goal.dart';
import '../models/fitness_goal_record.dart';
import '../models/food_entry.dart';
import '../models/user_profile.dart';
import 'database_exception.dart';
import 'fitai_database.dart';
import 'fitai_storage.dart';

/// Repository layer mediating between domain models, validation, and [FitAiDatabase].
class FitAiRepository {
  FitAiRepository({FitAiDatabase? database})
    : _database = database ?? createDefaultFitAiDatabase();

  final FitAiDatabase _database;

  Future<UserProfile?> getProfile() async {
    final profile = await _database.readProfile();
    if (profile == null || profile.name.isEmpty) return null;
    return profile;
  }

  Future<UserProfile> saveProfile(UserProfile profile) async {
    _validateProfile(profile);
    final goalRecord = FitnessGoalRecord(
      id: 'goal_${profile.updatedAt.microsecondsSinceEpoch}',
      userId: profile.id,
      goalType: profile.fitnessGoal,
      targetValue: profile.targetWeightKg,
      unit: 'kg',
      startDate: profile.updatedAt,
      status: GoalStatus.active,
    );
    await _database.writeProfile(profile, goalRecord: goalRecord);
    return profile;
  }

  Future<UserProfile?> updateFitnessGoal(
    FitnessGoal goal, {
    double? targetWeightKg,
    DateTime? updatedAt,
  }) async {
    final existing = await getProfile();
    if (existing == null) return null;
    final timestamp = updatedAt ?? DateTime.now();
    final updated = existing.copyWith(
      fitnessGoal: goal,
      targetWeightKg: targetWeightKg ?? existing.targetWeightKg,
      updatedAt: timestamp,
    );
    return saveProfile(updated);
  }

  Future<List<FitnessGoalRecord>> getFitnessGoals() async {
    return _database.readFitnessGoals();
  }

  Future<List<RunningSession>> getRunningSessions() async {
    final sessions = await _database.readRunningSessions();
    final sorted = List<RunningSession>.from(sessions)
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
    return sorted;
  }

  Future<RunningSession> addRunningSession(RunningSession session) async {
    _validateRunningSession(session);
    await _database.insertRunningSession(session);
    return session;
  }

  Future<void> deleteRunningSession(String id) async {
    if (id.trim().isEmpty) {
      throw const FitAiValidationException('ID sesi lari tidak valid.');
    }
    await _database.deleteRunningSession(id);
  }

  Future<List<WorkoutSession>> getWorkoutSessions() async {
    final sessions = await _database.readWorkoutSessions();
    final sorted = List<WorkoutSession>.from(sessions)
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
    return sorted;
  }

  Future<WorkoutSession> addWorkoutSession(WorkoutSession session) async {
    _validateWorkoutSession(session);
    await _database.insertWorkoutSession(session);
    return session;
  }

  Future<void> deleteWorkoutSession(String id) async {
    if (id.trim().isEmpty) {
      throw const FitAiValidationException('ID sesi latihan tidak valid.');
    }
    await _database.deleteWorkoutSession(id);
  }

  Future<List<FoodEntry>> getFoodEntries() async {
    final entries = await _database.readFoodEntries();
    final sorted = List<FoodEntry>.from(entries)
      ..sort((a, b) => b.consumedAt.compareTo(a.consumedAt));
    return sorted;
  }

  Future<FoodEntry> addFoodEntry(FoodEntry entry) async {
    _validateFoodEntry(entry);
    await _database.insertFoodEntry(entry);
    return entry;
  }

  Future<FoodEntry> updateFoodEntry(FoodEntry entry) async {
    _validateFoodEntry(entry);
    await _database.updateFoodEntry(entry);
    return entry;
  }

  Future<void> deleteFoodEntry(String id) async {
    if (id.trim().isEmpty) {
      throw const FitAiValidationException('ID makanan tidak valid.');
    }
    await _database.deleteFoodEntry(id);
  }

  Future<List<AiConversationMessage>> getAiMessages() async {
    final messages = await _database.readAiMessages();
    final sorted = List<AiConversationMessage>.from(messages)
      ..sort((a, b) => a.createdAt.compareTo(b.createdAt));
    return sorted;
  }

  Future<AiConversationMessage> addAiMessage(
    AiConversationMessage message,
  ) async {
    if (message.id.trim().isEmpty || message.message.trim().isEmpty) {
      throw const FitAiValidationException(
        'Pesan percakapan AI tidak boleh kosong.',
      );
    }
    await _database.insertAiMessage(message);
    return message;
  }

  Future<void> clearAiMessages() async {
    await _database.clearAiMessages();
  }

  Future<void> clearAll() async {
    await _database.clearAll();
  }

  Future<void> close() async {
    await _database.close();
  }

  void _validateProfile(UserProfile profile) {
    if (profile.name.trim().isEmpty) {
      throw const FitAiValidationException('Nama profil wajib diisi.');
    }
    if (profile.age < 10 || profile.age > 110) {
      throw const FitAiValidationException('Usia harus antara 10–110 tahun.');
    }
    if (profile.heightCm < 80 || profile.heightCm > 250) {
      throw const FitAiValidationException('Tinggi badan harus 80–250 cm.');
    }
    if (profile.weightKg < 25 || profile.weightKg > 300) {
      throw const FitAiValidationException('Berat badan harus 25–300 kg.');
    }
    if (profile.targetWeightKg < 25 || profile.targetWeightKg > 300) {
      throw const FitAiValidationException('Target berat harus 25–300 kg.');
    }
  }

  void _validateRunningSession(RunningSession session) {
    if (session.id.trim().isEmpty) {
      throw const FitAiValidationException('ID sesi lari wajib ada.');
    }
    if (session.title.trim().isEmpty) {
      throw const FitAiValidationException('Judul sesi lari wajib diisi.');
    }
    if (session.distanceMeters < 0 || session.durationSeconds < 0) {
      throw const FitAiValidationException(
        'Jarak dan durasi lari tidak boleh negatif.',
      );
    }
    if (session.caloriesBurned < 0) {
      throw const FitAiValidationException(
        'Kalori terbakar tidak boleh negatif.',
      );
    }
  }

  void _validateWorkoutSession(WorkoutSession session) {
    if (session.id.trim().isEmpty) {
      throw const FitAiValidationException('ID sesi latihan wajib ada.');
    }
    if (session.workoutName.trim().isEmpty) {
      throw const FitAiValidationException('Nama sesi latihan wajib diisi.');
    }
    if (session.durationSeconds < 0 || session.caloriesBurned < 0) {
      throw const FitAiValidationException(
        'Durasi dan kalori latihan tidak boleh negatif.',
      );
    }
    for (final ex in session.exerciseDetails) {
      if (ex.exerciseName.trim().isEmpty) {
        throw const FitAiValidationException(
          'Nama gerakan latihan wajib diisi.',
        );
      }
      if (ex.sets <= 0 ||
          ex.reps <= 0 ||
          ex.weightKg < 0 ||
          ex.restSeconds < 0) {
        throw const FitAiValidationException(
          'Data set, repetisi, beban, atau istirahat tidak valid.',
        );
      }
    }
  }

  void _validateFoodEntry(FoodEntry entry) {
    if (entry.id.trim().isEmpty) {
      throw const FitAiValidationException('ID makanan wajib ada.');
    }
    if (entry.foodName.trim().isEmpty) {
      throw const FitAiValidationException('Nama makanan wajib diisi.');
    }
    if (entry.calories < 0 ||
        entry.protein < 0 ||
        entry.carbohydrates < 0 ||
        entry.fat < 0) {
      throw const FitAiValidationException(
        'Nilai kalori dan makronutrien tidak boleh negatif.',
      );
    }
  }
}
