import 'fitness_goal.dart';

/// Transparent calculation output distinguishing BMR, TDEE, and goal-adjusted targets.
class EnergyCalculationResult {
  const EnergyCalculationResult({
    required this.bmrKcal,
    required this.tdeeKcal,
    required this.targetCaloriesKcal,
    required this.proteinTargetGrams,
    required this.carbsTargetGrams,
    required this.fatTargetGrams,
    required this.dailyActiveMinutesTarget,
    required this.dailyBurnTargetKcal,
    required this.goal,
    required this.activityLevel,
    required this.methodName,
    required this.bmrFormulaExplanation,
    required this.tdeeFormulaExplanation,
    required this.goalAdjustmentExplanation,
    required this.bmrVsTdeeNote,
    required this.medicalDisclaimer,
    required this.usedNeutralGenderOffset,
  });

  /// Basal Metabolic Rate: energy needed at complete rest (estimated).
  final int bmrKcal;

  /// Total Daily Energy Expenditure: estimated total daily burn including activity level.
  final int tdeeKcal;

  /// Daily calorie intake target adjusted for the selected [FitnessGoal].
  final int targetCaloriesKcal;

  final int proteinTargetGrams;
  final int carbsTargetGrams;
  final int fatTargetGrams;
  final int dailyActiveMinutesTarget;
  final int dailyBurnTargetKcal;
  final FitnessGoal goal;
  final ActivityLevel activityLevel;

  final String methodName;
  final String bmrFormulaExplanation;
  final String tdeeFormulaExplanation;
  final String goalAdjustmentExplanation;
  final String bmrVsTdeeNote;
  final String medicalDisclaimer;
  final bool usedNeutralGenderOffset;
}
