import 'package:fitai/models/fitness_goal.dart';
import 'package:fitai/models/user_profile.dart';
import 'package:fitai/services/energy_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const calculator = EnergyCalculator();

  UserProfile buildProfile({
    Gender gender = Gender.male,
    FitnessGoal goal = FitnessGoal.maintainFitness,
    ActivityLevel activityLevel = ActivityLevel.moderatelyActive,
  }) {
    return UserProfile(
      name: 'Raka',
      age: 28,
      heightCm: 175,
      weightKg: 70,
      gender: gender,
      fitnessGoal: goal,
      activityLevel: activityLevel,
      targetWeightKg: 68,
      workoutPreferences: const [WorkoutPreference.running],
      updatedAt: DateTime(2026, 12, 12, 9, 0),
    );
  }

  group('EnergyCalculator', () {
    test('calculates Mifflin-St Jeor BMR and TDEE distinctly for male', () {
      final result = calculator.calculate(buildProfile(gender: Gender.male));
      // (10*70) + (6.25*175) - (5*28) + 5 = 700 + 1093.75 - 140 + 5 = 1658.75 -> 1659
      expect(result.bmrKcal, 1659);
      // 1659 * 1.55 = 2571.45 -> 2571
      expect(result.tdeeKcal, 2571);
      expect(result.tdeeKcal, greaterThan(result.bmrKcal));
      expect(result.usedNeutralGenderOffset, isFalse);
      expect(result.methodName, contains('Mifflin-St Jeor'));
      expect(result.medicalDisclaimer, contains('bukan pengukuran medis'));
      expect(result.bmrVsTdeeNote, contains('BMR'));
      expect(result.bmrVsTdeeNote, contains('TDEE'));
    });

    test('calculates Mifflin-St Jeor BMR for female', () {
      final result = calculator.calculate(buildProfile(gender: Gender.female));
      // 700 + 1093.75 - 140 - 161 = 1492.75 -> 1493
      expect(result.bmrKcal, 1493);
      expect(result.usedNeutralGenderOffset, isFalse);
    });

    test(
      'uses transparent neutral midpoint when optional gender is unspecified',
      () {
        final result = calculator.calculate(
          buildProfile(gender: Gender.unspecified),
        );
        // 700 + 1093.75 - 140 - 78 = 1575.75 -> 1576
        expect(result.bmrKcal, 1576);
        expect(result.usedNeutralGenderOffset, isTrue);
        expect(result.bmrFormulaExplanation, contains('- 78'));
      },
    );

    test('adjusts daily calorie target across all 5 fitness goals', () {
      final loss = calculator.calculate(
        buildProfile(goal: FitnessGoal.weightLoss),
      );
      final gain = calculator.calculate(
        buildProfile(goal: FitnessGoal.muscleGain),
      );
      final maintain = calculator.calculate(
        buildProfile(goal: FitnessGoal.maintainFitness),
      );
      final endurance = calculator.calculate(
        buildProfile(goal: FitnessGoal.improveEndurance),
      );
      final general = calculator.calculate(
        buildProfile(goal: FitnessGoal.generalFitness),
      );

      expect(loss.targetCaloriesKcal, lessThan(loss.tdeeKcal));
      expect(gain.targetCaloriesKcal, greaterThan(gain.tdeeKcal));
      expect(maintain.targetCaloriesKcal, maintain.tdeeKcal);
      expect(endurance.targetCaloriesKcal, greaterThan(endurance.tdeeKcal));
      expect(general.targetCaloriesKcal, general.tdeeKcal);
    });
  });
}
