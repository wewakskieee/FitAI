/// Fitness goals supported across FitAI profile and dashboard targets.
enum FitnessGoal {
  weightLoss(
    label: 'Penurunan Berat Badan',
    shortLabel: 'Turun Berat',
    description:
        'Defisit kalori moderat untuk menurunkan berat badan secara bertahap.',
    calorieAdjustmentKcal: -400,
    proteinRatio: 0.30,
    carbsRatio: 0.40,
    fatRatio: 0.30,
    dailyActiveMinutesTarget: 45,
    dailyBurnTargetKcal: 350,
  ),
  muscleGain(
    label: 'Massa Otot',
    shortLabel: 'Massa Otot',
    description: 'Surplus kalori ringan dengan asupan protein lebih tinggi untuk mendukung latihan beban.',
    calorieAdjustmentKcal: 300,
    proteinRatio: 0.30,
    carbsRatio: 0.45,
    fatRatio: 0.25,
    dailyActiveMinutesTarget: 45,
    dailyBurnTargetKcal: 300,
  ),
  maintainFitness(
    label: 'Jaga Kebugaran',
    shortLabel: 'Jaga Kondisi',
    description: 'Asupan seimbang setara estimasi TDEE untuk menjaga berat badan dan kebugaran.',
    calorieAdjustmentKcal: 0,
    proteinRatio: 0.25,
    carbsRatio: 0.45,
    fatRatio: 0.30,
    dailyActiveMinutesTarget: 35,
    dailyBurnTargetKcal: 250,
  ),
  improveEndurance(
    label: 'Tingkatkan Daya Tahan',
    shortLabel: 'Daya Tahan',
    description: 'Dukungan karbohidrat lebih tinggi untuk sesi lari dan latihan kardio berdurasi panjang.',
    calorieAdjustmentKcal: 150,
    proteinRatio: 0.22,
    carbsRatio: 0.53,
    fatRatio: 0.25,
    dailyActiveMinutesTarget: 50,
    dailyBurnTargetKcal: 400,
  ),
  generalFitness(
    label: 'Kebugaran Umum',
    shortLabel: 'Bugar Umum',
    description:
        'Keseimbangan aktivitas harian dan nutrisi untuk kebugaran menyeluruh.',
    calorieAdjustmentKcal: 0,
    proteinRatio: 0.25,
    carbsRatio: 0.45,
    fatRatio: 0.30,
    dailyActiveMinutesTarget: 30,
    dailyBurnTargetKcal: 250,
  );

  const FitnessGoal({
    required this.label,
    required this.shortLabel,
    required this.description,
    required this.calorieAdjustmentKcal,
    required this.proteinRatio,
    required this.carbsRatio,
    required this.fatRatio,
    required this.dailyActiveMinutesTarget,
    required this.dailyBurnTargetKcal,
  });

  final String label;
  final String shortLabel;
  final String description;
  final int calorieAdjustmentKcal;
  final double proteinRatio;
  final double carbsRatio;
  final double fatRatio;
  final int dailyActiveMinutesTarget;
  final int dailyBurnTargetKcal;

  static FitnessGoal fromStorage(String? value) {
    return FitnessGoal.values.firstWhere(
      (goal) => goal.name == value,
      orElse: () => FitnessGoal.generalFitness,
    );
  }
}

/// Activity level multipliers used in standard TDEE estimation.
enum ActivityLevel {
  sedentary(
    label: 'Kurang Aktif',
    description: 'Aktivitas minim, sebagian besar duduk/kerja meja.',
    multiplier: 1.2,
  ),
  lightlyActive(
    label: 'Aktif Ringan',
    description: 'Olahraga ringan atau jalan santai 1–3 hari/minggu.',
    multiplier: 1.375,
  ),
  moderatelyActive(
    label: 'Aktif Sedang',
    description: 'Olahraga intensitas sedang 3–5 hari/minggu.',
    multiplier: 1.55,
  ),
  veryActive(
    label: 'Sangat Aktif',
    description: 'Latihan intensif atau olahraga berat 6–7 hari/minggu.',
    multiplier: 1.725,
  ),
  extraActive(
    label: 'Ekstra Aktif',
    description: 'Latihan sangat berat harian atau pekerjaan fisik aktif.',
    multiplier: 1.9,
  );

  const ActivityLevel({
    required this.label,
    required this.description,
    required this.multiplier,
  });

  final String label;
  final String description;
  final double multiplier;

  static ActivityLevel fromStorage(String? value) {
    return ActivityLevel.values.firstWhere(
      (level) => level.name == value,
      orElse: () => ActivityLevel.moderatelyActive,
    );
  }
}

/// Optional gender selection used solely for transparent BMR formula offset.
enum Gender {
  unspecified(label: 'Tidak disebutkan'),
  male(label: 'Laki-laki'),
  female(label: 'Perempuan');

  const Gender({required this.label});

  final String label;

  static Gender fromStorage(String? value) {
    return Gender.values.firstWhere(
      (g) => g.name == value,
      orElse: () => Gender.unspecified,
    );
  }
}

/// Common workout preferences selectable in the user profile.
enum WorkoutPreference {
  running(label: 'Lari'),
  strength(label: 'Latihan Beban'),
  hiit(label: 'HIIT'),
  bodyweight(label: 'Bodyweight'),
  cycling(label: 'Bersepeda'),
  yoga(label: 'Yoga & Mobilitas');

  const WorkoutPreference({required this.label});

  final String label;

  static WorkoutPreference? tryFromStorage(String value) {
    for (final pref in WorkoutPreference.values) {
      if (pref.name == value) return pref;
    }
    return null;
  }
}
