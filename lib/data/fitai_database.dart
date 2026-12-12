import '../models/activity_record.dart';
import '../models/ai_message.dart';
import '../models/fitness_goal_record.dart';
import '../models/food_entry.dart';
import '../models/user_profile.dart';

/// Storage contract representing FitAI's persistent database operations.
abstract class FitAiDatabase {
  Future<UserProfile?> readProfile();
  Future<void> writeProfile(
    UserProfile profile, {
    FitnessGoalRecord? goalRecord,
  });

  Future<List<FitnessGoalRecord>> readFitnessGoals();

  Future<List<RunningSession>> readRunningSessions();
  Future<void> insertRunningSession(RunningSession session);
  Future<void> deleteRunningSession(String id);

  Future<List<WorkoutSession>> readWorkoutSessions();
  Future<void> insertWorkoutSession(WorkoutSession session);
  Future<void> deleteWorkoutSession(String id);

  Future<List<FoodEntry>> readFoodEntries();
  Future<void> insertFoodEntry(FoodEntry entry);
  Future<void> updateFoodEntry(FoodEntry entry);
  Future<void> deleteFoodEntry(String id);

  Future<List<AiConversationMessage>> readAiMessages();
  Future<void> insertAiMessage(AiConversationMessage message);
  Future<void> clearAiMessages();

  Future<void> clearAll();
  Future<void> close();
}

/// In-memory [FitAiDatabase] implementation useful for fast widget tests.
class InMemoryFitAiDatabase implements FitAiDatabase {
  UserProfile? _profile;
  final List<FitnessGoalRecord> _fitnessGoals = [];
  final List<RunningSession> _runningSessions = [];
  final List<WorkoutSession> _workoutSessions = [];
  final List<FoodEntry> _foodEntries = [];
  final List<AiConversationMessage> _aiMessages = [];

  @override
  Future<UserProfile?> readProfile() async => _profile;

  @override
  Future<void> writeProfile(
    UserProfile profile, {
    FitnessGoalRecord? goalRecord,
  }) async {
    _profile = profile;
    if (goalRecord != null) {
      for (var i = 0; i < _fitnessGoals.length; i++) {
        if (_fitnessGoals[i].status == GoalStatus.active) {
          final old = _fitnessGoals[i];
          _fitnessGoals[i] = FitnessGoalRecord(
            id: old.id,
            userId: old.userId,
            goalType: old.goalType,
            targetValue: old.targetValue,
            unit: old.unit,
            startDate: old.startDate,
            endDate: goalRecord.startDate,
            status: GoalStatus.archived,
          );
        }
      }
      _fitnessGoals.insert(0, goalRecord);
    }
  }

  @override
  Future<List<FitnessGoalRecord>> readFitnessGoals() async =>
      List.unmodifiable(_fitnessGoals);

  @override
  Future<List<RunningSession>> readRunningSessions() async =>
      List.unmodifiable(_runningSessions);

  @override
  Future<void> insertRunningSession(RunningSession session) async {
    _runningSessions.add(session);
  }

  @override
  Future<void> deleteRunningSession(String id) async {
    _runningSessions.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<WorkoutSession>> readWorkoutSessions() async =>
      List.unmodifiable(_workoutSessions);

  @override
  Future<void> insertWorkoutSession(WorkoutSession session) async {
    _workoutSessions.add(session);
  }

  @override
  Future<void> deleteWorkoutSession(String id) async {
    _workoutSessions.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<FoodEntry>> readFoodEntries() async =>
      List.unmodifiable(_foodEntries);

  @override
  Future<void> insertFoodEntry(FoodEntry entry) async {
    _foodEntries.add(entry);
  }

  @override
  Future<void> updateFoodEntry(FoodEntry entry) async {
    final idx = _foodEntries.indexWhere((e) => e.id == entry.id);
    if (idx >= 0) {
      _foodEntries[idx] = entry;
    }
  }

  @override
  Future<void> deleteFoodEntry(String id) async {
    _foodEntries.removeWhere((item) => item.id == id);
  }

  @override
  Future<List<AiConversationMessage>> readAiMessages() async =>
      List.unmodifiable(_aiMessages);

  @override
  Future<void> insertAiMessage(AiConversationMessage message) async {
    _aiMessages.add(message);
  }

  @override
  Future<void> clearAiMessages() async {
    _aiMessages.clear();
  }

  @override
  Future<void> clearAll() async {
    _profile = null;
    _fitnessGoals.clear();
    _runningSessions.clear();
    _workoutSessions.clear();
    _foodEntries.clear();
    _aiMessages.clear();
  }

  @override
  Future<void> close() async {}
}
