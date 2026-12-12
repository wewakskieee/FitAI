import 'package:material_ui/material_ui.dart';

import '../data/fitai_repository.dart';
import '../models/activity_record.dart';
import '../models/ai_message.dart';
import '../models/energy_estimate.dart';
import '../models/fitness_goal.dart';
import '../models/fitness_goal_record.dart';
import '../models/food_entry.dart';
import '../models/user_profile.dart';
import '../services/date_formatter.dart';
import '../services/energy_calculator.dart';

/// Central reactive state provider connecting [FitAiRepository] to the UI.
class FitAiProvider extends ChangeNotifier {
  FitAiProvider({
    required FitAiRepository repository,
    EnergyCalculator calculator = const EnergyCalculator(),
    DateTime Function()? nowProvider,
  }) : _repository = repository,
       _calculator = calculator,
       _nowProvider = nowProvider ?? DateTime.now;

  final FitAiRepository _repository;
  final EnergyCalculator _calculator;
  final DateTime Function() _nowProvider;

  bool _isLoading = true;
  String? _errorMessage;
  UserProfile? _profile;
  List<FitnessGoalRecord> _fitnessGoals = const [];
  List<RunningSession> _runningSessions = const [];
  List<WorkoutSession> _workoutSessions = const [];
  List<FoodEntry> _foodEntries = const [];
  List<AiConversationMessage> _aiMessages = const [];

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  DateTime get now => _nowProvider();

  UserProfile? get profile => _profile;
  bool get hasProfile => _profile != null;

  EnergyCalculationResult? get energyEstimate =>
      _profile == null ? null : _calculator.calculate(_profile!);

  List<FitnessGoalRecord> get fitnessGoals => List.unmodifiable(_fitnessGoals);

  List<RunningSession> get runningSessions =>
      List.unmodifiable(_runningSessions);

  List<WorkoutSession> get workoutSessions =>
      List.unmodifiable(_workoutSessions);

  List<FoodEntry> get foodEntries => List.unmodifiable(_foodEntries);

  List<AiConversationMessage> get aiMessages => List.unmodifiable(_aiMessages);

  List<FoodEntry> get todayFoodEntries {
    final current = now;
    return _foodEntries
        .where((entry) => DateFormatter.isSameDay(entry.consumedAt, current))
        .toList(growable: false);
  }

  List<RunningSession> get todayRunningSessions {
    final current = now;
    return _runningSessions
        .where((run) => DateFormatter.isSameDay(run.startTime, current))
        .toList(growable: false);
  }

  List<WorkoutSession> get todayWorkoutSessions {
    final current = now;
    return _workoutSessions
        .where((workout) => DateFormatter.isSameDay(workout.startTime, current))
        .toList(growable: false);
  }

  /// Combined recent activities (running + workout) ordered newest first.
  List<RecentActivityItem> get recentActivities {
    final items = <RecentActivityItem>[
      ..._runningSessions.map(RecentActivityItem.fromRunning),
      ..._workoutSessions.map(RecentActivityItem.fromWorkout),
    ]..sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return items;
  }

  /// Aggregated activity stats for today derived strictly from logged user records.
  DailyActivitySummary get todayActivitySummary {
    final runs = todayRunningSessions;
    final workouts = todayWorkoutSessions;
    if (runs.isEmpty && workouts.isEmpty) {
      return DailyActivitySummary.empty;
    }

    var calories = 0;
    var duration = 0;
    var distance = 0.0;

    for (final run in runs) {
      calories += run.caloriesBurned;
      duration += run.durationMinutes;
      distance += run.distanceKm;
    }
    for (final workout in workouts) {
      calories += workout.caloriesBurned;
      duration += workout.durationMinutes;
    }

    return DailyActivitySummary(
      totalCaloriesBurned: calories,
      totalDurationMinutes: duration,
      totalRunningDistanceKm: distance,
      workoutSessionCount: workouts.length,
      runningSessionCount: runs.length,
    );
  }

  /// Aggregated nutrition totals for today derived strictly from logged food entries.
  DailyNutritionSummary get todayNutritionSummary {
    final entries = todayFoodEntries;
    if (entries.isEmpty) {
      return DailyNutritionSummary.empty;
    }

    var calories = 0;
    var protein = 0.0;
    var carbs = 0.0;
    var fat = 0.0;

    for (final entry in entries) {
      calories += entry.calories;
      protein += entry.protein;
      carbs += entry.carbohydrates;
      fat += entry.fat;
    }

    return DailyNutritionSummary(
      totalCaloriesIn: calories,
      totalProteinGrams: protein,
      totalCarbsGrams: carbs,
      totalFatGrams: fat,
      entryCount: entries.length,
    );
  }

  /// Activity goal progress (0.0 to 1.0) based on today's active minutes vs goal target.
  double get activityProgress {
    final estimate = energyEstimate;
    if (estimate == null || estimate.dailyActiveMinutesTarget <= 0) {
      return 0.0;
    }
    final ratio =
        todayActivitySummary.totalDurationMinutes /
        estimate.dailyActiveMinutesTarget;
    return ratio.clamp(0.0, 1.0);
  }

  /// Nutrition goal progress (0.0 to 1.0) based on today's calories in vs target calories.
  double get nutritionProgress {
    final estimate = energyEstimate;
    if (estimate == null || estimate.targetCaloriesKcal <= 0) {
      return 0.0;
    }
    final ratio =
        todayNutritionSummary.totalCaloriesIn / estimate.targetCaloriesKcal;
    return ratio.clamp(0.0, 1.0);
  }

  /// Loads profile, goals, activities, food logs, and AI messages from the repository.
  Future<void> load() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final results = await Future.wait([
        _repository.getProfile(),
        _repository.getFitnessGoals(),
        _repository.getRunningSessions(),
        _repository.getWorkoutSessions(),
        _repository.getFoodEntries(),
        _repository.getAiMessages(),
      ]);

      _profile = results[0] as UserProfile?;
      _fitnessGoals = results[1] as List<FitnessGoalRecord>;
      _runningSessions = results[2] as List<RunningSession>;
      _workoutSessions = results[3] as List<WorkoutSession>;
      _foodEntries = results[4] as List<FoodEntry>;
      _aiMessages = results[5] as List<AiConversationMessage>;
    } catch (error) {
      _errorMessage = 'Gagal memuat data FitAI: $error';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> saveProfile(UserProfile profile) async {
    final normalized = profile.copyWith(updatedAt: now);
    _profile = await _repository.saveProfile(normalized);
    _fitnessGoals = await _repository.getFitnessGoals();
    notifyListeners();
  }

  Future<void> changeFitnessGoal(
    FitnessGoal goal, {
    double? targetWeightKg,
  }) async {
    final updated = await _repository.updateFitnessGoal(
      goal,
      targetWeightKg: targetWeightKg,
      updatedAt: now,
    );
    if (updated != null) {
      _profile = updated;
      _fitnessGoals = await _repository.getFitnessGoals();
      notifyListeners();
    }
  }

  Future<void> addRunningSession({
    required String title,
    required double distanceKm,
    required int durationMinutes,
    required int caloriesBurned,
    int? durationSeconds,
    List<RoutePoint> routeData = const [],
    DateTime? startedAt,
    String? notes,
  }) async {
    final timestamp = startedAt ?? now;
    final actualDurationSecs = durationSeconds ?? (durationMinutes * 60);
    final session = RunningSession(
      id: 'run_${timestamp.microsecondsSinceEpoch}',
      userId: _profile?.id ?? UserProfile.defaultUserId,
      title: title.trim().isEmpty ? 'Sesi Lari' : title.trim(),
      distanceMeters: distanceKm * 1000.0,
      durationSeconds: actualDurationSecs,
      caloriesBurned: caloriesBurned,
      startTime: timestamp,
      endTime: timestamp.add(Duration(seconds: actualDurationSecs)),
      routeData: routeData,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
    );
    await _repository.addRunningSession(session);
    _runningSessions = [session, ..._runningSessions]
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
    notifyListeners();
  }

  Future<void> deleteRunningSession(String id) async {
    await _repository.deleteRunningSession(id);
    _runningSessions = _runningSessions.where((s) => s.id != id).toList();
    notifyListeners();
  }

  Future<void> addWorkoutSession({
    required String title,
    required WorkoutPreference category,
    required int durationMinutes,
    required int caloriesBurned,
    required int totalSets,
    int? durationSeconds,
    List<String> exercises = const [],
    List<WorkoutExercise> exerciseDetails = const [],
    DateTime? startedAt,
    String? notes,
  }) async {
    final timestamp = startedAt ?? now;
    final sessionId = 'wrk_${timestamp.microsecondsSinceEpoch}';
    final actualDurationSecs = durationSeconds ?? (durationMinutes * 60);

    final resolvedDetails = exerciseDetails.isNotEmpty
        ? exerciseDetails
              .map(
                (ex) => WorkoutExercise(
                  id: ex.id,
                  sessionId: sessionId,
                  exerciseName: ex.exerciseName,
                  sets: ex.sets,
                  reps: ex.reps,
                  weightKg: ex.weightKg,
                  restSeconds: ex.restSeconds,
                ),
              )
              .toList()
        : exercises
              .asMap()
              .entries
              .map(
                (entry) => WorkoutExercise(
                  id: '${sessionId}_ex_${entry.key}',
                  sessionId: sessionId,
                  exerciseName: entry.value,
                  sets: 1,
                  reps: 10,
                  weightKg: 0,
                ),
              )
              .toList();

    final session = WorkoutSession(
      id: sessionId,
      userId: _profile?.id ?? UserProfile.defaultUserId,
      workoutName: title.trim().isEmpty ? category.label : title.trim(),
      category: category,
      startTime: timestamp,
      endTime: timestamp.add(Duration(seconds: actualDurationSecs)),
      durationSeconds: actualDurationSecs,
      caloriesBurned: caloriesBurned,
      totalSets: totalSets,
      exerciseDetails: resolvedDetails,
      exercises: exercises,
      notes: notes?.trim().isEmpty == true ? null : notes?.trim(),
    );
    await _repository.addWorkoutSession(session);
    _workoutSessions = [session, ..._workoutSessions]
      ..sort((a, b) => b.startTime.compareTo(a.startTime));
    notifyListeners();
  }

  Future<void> deleteWorkoutSession(String id) async {
    await _repository.deleteWorkoutSession(id);
    _workoutSessions = _workoutSessions.where((s) => s.id != id).toList();
    notifyListeners();
  }

  Future<void> addFoodEntry({
    required String name,
    String servingSize = '1 porsi',
    required MealType mealType,
    required int calories,
    required double proteinGrams,
    required double carbsGrams,
    required double fatGrams,
    DateTime? loggedAt,
  }) async {
    final timestamp = loggedAt ?? now;
    final entry = FoodEntry(
      id: 'food_${timestamp.microsecondsSinceEpoch}',
      userId: _profile?.id ?? UserProfile.defaultUserId,
      foodName: name.trim(),
      servingSize: servingSize.trim().isEmpty ? '1 porsi' : servingSize.trim(),
      mealCategory: mealType,
      calories: calories,
      protein: proteinGrams,
      carbohydrates: carbsGrams,
      fat: fatGrams,
      consumedAt: timestamp,
    );
    await _repository.addFoodEntry(entry);
    _foodEntries = [
      entry,
      ..._foodEntries.where((existing) => existing.id != entry.id),
    ]..sort((a, b) => b.consumedAt.compareTo(a.consumedAt));
    notifyListeners();
  }

  Future<void> updateFoodEntry(FoodEntry updatedEntry) async {
    await _repository.updateFoodEntry(updatedEntry);
    _foodEntries =
        _foodEntries
            .map((e) => e.id == updatedEntry.id ? updatedEntry : e)
            .toList()
          ..sort((a, b) => b.consumedAt.compareTo(a.consumedAt));
    notifyListeners();
  }

  Future<void> deleteFoodEntry(String id) async {
    await _repository.deleteFoodEntry(id);
    _foodEntries = _foodEntries.where((f) => f.id != id).toList();
    notifyListeners();
  }

  Future<void> addAiMessage({
    required AiMessageRole role,
    required String message,
    DateTime? createdAt,
  }) async {
    final timestamp = createdAt ?? now;
    final record = AiConversationMessage(
      id: 'ai_${timestamp.microsecondsSinceEpoch}_${role.name}',
      userId: _profile?.id ?? UserProfile.defaultUserId,
      role: role,
      message: message.trim(),
      createdAt: timestamp,
    );
    await _repository.addAiMessage(record);
    _aiMessages = [..._aiMessages, record];
    notifyListeners();
  }

  Future<void> clearAiMessages() async {
    await _repository.clearAiMessages();
    _aiMessages = const [];
    notifyListeners();
  }

  Future<void> resetAllData() async {
    await _repository.clearAll();
    _profile = null;
    _fitnessGoals = const [];
    _runningSessions = const [];
    _workoutSessions = const [];
    _foodEntries = const [];
    _aiMessages = const [];
    notifyListeners();
  }
}

/// InheritedNotifier scope giving descendants reactive or one-shot access to [FitAiProvider].
class FitAiScope extends InheritedNotifier<FitAiProvider> {
  const FitAiScope({
    super.key,
    required FitAiProvider provider,
    required super.child,
  }) : super(notifier: provider);

  /// Subscribes the calling widget to updates from [FitAiProvider].
  static FitAiProvider of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<FitAiScope>();
    assert(scope != null, 'FitAiScope not found in widget tree');
    return scope!.notifier!;
  }

  /// Reads [FitAiProvider] without subscribing to rebuilds (safe in callbacks).
  static FitAiProvider read(BuildContext context) {
    final scope = context.getInheritedWidgetOfExactType<FitAiScope>();
    assert(scope != null, 'FitAiScope not found in widget tree');
    return scope!.notifier!;
  }
}
