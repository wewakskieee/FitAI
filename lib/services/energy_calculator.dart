import '../models/energy_estimate.dart';
import '../models/fitness_goal.dart';
import '../models/user_profile.dart';

/// Pure calculator for transparent BMR, TDEE, and daily macro/activity targets.
class EnergyCalculator {
  const EnergyCalculator();

  static const String medicalDisclaimerText =
      'Hasil BMR, TDEE, dan target kalori merupakan estimasi matematis umum, bukan pengukuran medis atau klinis. Konsultasikan dengan dokter atau ahli gizi terdaftar untuk kebutuhan medis khusus.';

  static const String bmrVsTdeeDistinctionText =
      'BMR (Basal Metabolic Rate) adalah estimasi energi minimum yang dibutuhkan tubuh saat istirahat total untuk fungsi vital. '
      'TDEE (Total Daily Energy Expenditure) adalah estimasi total energi harian dengan mengalikan BMR terhadap tingkat aktivitas fisik Anda.';

  /// Calculates BMR, TDEE, and goal-based targets from [profile].
  EnergyCalculationResult calculate(UserProfile profile) {
    final base =
        (10.0 * profile.weightKg) +
        (6.25 * profile.heightCm) -
        (5.0 * profile.age);

    final double genderOffset;
    final String genderFormulaNote;
    final bool usedNeutralOffset;

    switch (profile.gender) {
      case Gender.male:
        genderOffset = 5.0;
        genderFormulaNote = '+ 5 (Laki-laki)';
        usedNeutralOffset = false;
      case Gender.female:
        genderOffset = -161.0;
        genderFormulaNote = '- 161 (Perempuan)';
        usedNeutralOffset = false;
      case Gender.unspecified:
        // Neutral midpoint between +5 and -161 when optional gender is omitted.
        genderOffset = -78.0;
        genderFormulaNote = '- 78 (nilai tengah netral karena jenis kelamin opsional tidak dipilih)';
        usedNeutralOffset = true;
    }

    final rawBmr = (base + genderOffset).clamp(800.0, 5000.0);
    final bmrKcal = rawBmr.round();

    final rawTdee = bmrKcal * profile.activityLevel.multiplier;
    final tdeeKcal = rawTdee.round();

    final adjustment = profile.fitnessGoal.calorieAdjustmentKcal;
    final rawTarget = tdeeKcal + adjustment;
    // Keep target above a safe minimum relative to BMR/floor.
    final safeMinimum = profile.fitnessGoal == FitnessGoal.weightLoss
        ? (bmrKcal * 0.95).round().clamp(1200, 4000)
        : 1200;
    final targetCaloriesKcal = rawTarget < safeMinimum
        ? safeMinimum
        : rawTarget;

    // Macros derived transparently from target calories:
    // Protein = 4 kcal/g, Carbs = 4 kcal/g, Fat = 9 kcal/g.
    final proteinTargetGrams =
        ((targetCaloriesKcal * profile.fitnessGoal.proteinRatio) / 4.0).round();
    final carbsTargetGrams =
        ((targetCaloriesKcal * profile.fitnessGoal.carbsRatio) / 4.0).round();
    final fatTargetGrams =
        ((targetCaloriesKcal * profile.fitnessGoal.fatRatio) / 9.0).round();

    final bmrFormulaExplanation =
        'Mifflin-St Jeor: (10 × ${profile.weightKg.toStringAsFixed(1)} kg) + '
        '(6.25 × ${profile.heightCm.toStringAsFixed(0)} cm) - '
        '(5 × ${profile.age} thn) $genderFormulaNote = $bmrKcal kkal/hari';

    final tdeeFormulaExplanation =
        'TDEE = BMR ($bmrKcal kkal) × ${profile.activityLevel.multiplier} '
        '(${profile.activityLevel.label}) = $tdeeKcal kkal/hari';

    final String adjustmentText;
    if (adjustment < 0) {
      adjustmentText = 'defisit ${adjustment.abs()} kkal dari TDEE';
    } else if (adjustment > 0) {
      adjustmentText = 'surplus +$adjustment kkal dari TDEE';
    } else {
      adjustmentText = 'setara TDEE (0 kkal penyesuaian)';
    }

    final goalAdjustmentExplanation =
        'Target ${profile.fitnessGoal.label}: $adjustmentText → $targetCaloriesKcal kkal/hari '
        '(Protein $proteinTargetGrams g, Karbohidrat $carbsTargetGrams g, Lemak $fatTargetGrams g).';

    return EnergyCalculationResult(
      bmrKcal: bmrKcal,
      tdeeKcal: tdeeKcal,
      targetCaloriesKcal: targetCaloriesKcal,
      proteinTargetGrams: proteinTargetGrams,
      carbsTargetGrams: carbsTargetGrams,
      fatTargetGrams: fatTargetGrams,
      dailyActiveMinutesTarget: profile.fitnessGoal.dailyActiveMinutesTarget,
      dailyBurnTargetKcal: profile.fitnessGoal.dailyBurnTargetKcal,
      goal: profile.fitnessGoal,
      activityLevel: profile.activityLevel,
      methodName: 'Mifflin-St Jeor (BMR) & Faktor Aktivitas (TDEE)',
      bmrFormulaExplanation: bmrFormulaExplanation,
      tdeeFormulaExplanation: tdeeFormulaExplanation,
      goalAdjustmentExplanation: goalAdjustmentExplanation,
      bmrVsTdeeNote: bmrVsTdeeDistinctionText,
      medicalDisclaimer: medicalDisclaimerText,
      usedNeutralGenderOffset: usedNeutralOffset,
    );
  }

  /// Estimates running burn (kcal) via distance and body weight (~1.036 kcal/kg/km)
  /// or duration-based MET fallback if distance is 0.
  static int estimateRunningBurnKcal({
    required double weightKg,
    required double distanceKm,
    required int durationMinutes,
  }) {
    final safeWeight = weightKg > 0 ? weightKg : 65.0;
    if (distanceKm > 0) {
      return (safeWeight * distanceKm * 1.036).round().clamp(0, 5000);
    }
    if (durationMinutes > 0) {
      // Moderate jogging ~7.0 MET: kcal = MET * 3.5 * weightKg / 200 * minutes
      return ((7.0 * 3.5 * safeWeight / 200.0) * durationMinutes).round().clamp(
        0,
        5000,
      );
    }
    return 0;
  }

  /// Estimates workout burn (kcal) using standard MET formula:
  /// kcal/min = MET * 3.5 * weightKg / 200.
  static int estimateWorkoutBurnKcal({
    required double weightKg,
    required WorkoutPreference category,
    required int durationMinutes,
  }) {
    if (durationMinutes <= 0) return 0;
    final safeWeight = weightKg > 0 ? weightKg : 65.0;
    final met = switch (category) {
      WorkoutPreference.running => 8.3,
      WorkoutPreference.hiit => 8.0,
      WorkoutPreference.cycling => 6.8,
      WorkoutPreference.strength => 5.0,
      WorkoutPreference.bodyweight => 4.8,
      WorkoutPreference.yoga => 3.0,
    };
    return ((met * 3.5 * safeWeight / 200.0) * durationMinutes).round().clamp(
      0,
      5000,
    );
  }
}
