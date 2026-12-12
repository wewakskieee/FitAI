/// Seven core muscle groups covered in the FitAI Exercise Library.
enum MuscleGroup {
  chest(label: 'Chest (Dada)'),
  back(label: 'Back (Punggung)'),
  shoulders(label: 'Shoulders (Bahu)'),
  biceps(label: 'Biceps'),
  triceps(label: 'Triceps'),
  legs(label: 'Legs (Kaki)'),
  core(label: 'Core (Perut)');

  const MuscleGroup({required this.label});

  final String label;
}

/// Difficulty tier for strength exercises.
enum ExerciseDifficulty {
  beginner(label: 'Pemula'),
  intermediate(label: 'Menengah'),
  advanced(label: 'Lanjutan');

  const ExerciseDifficulty({required this.label});

  final String label;
}

/// Exercise definition in the FitAI Exercise Library.
class ExerciseDefinition {
  const ExerciseDefinition({
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.equipment,
    required this.instructions,
    required this.difficulty,
    this.defaultSets = 3,
    this.defaultReps = 10,
    this.defaultWeightKg = 20.0,
    this.defaultRestSeconds = 60,
  });

  final String id;
  final String name;
  final MuscleGroup muscleGroup;
  final String equipment;
  final String instructions;
  final ExerciseDifficulty difficulty;
  final int defaultSets;
  final int defaultReps;
  final double defaultWeightKg;
  final int defaultRestSeconds;
}

/// Curated offline catalog covering all 7 muscle groups.
class ExerciseLibrary {
  const ExerciseLibrary._();

  static const List<ExerciseDefinition> exercises = [
    // Chest
    ExerciseDefinition(
      id: 'chest_bench_press',
      name: 'Barbell Bench Press',
      muscleGroup: MuscleGroup.chest,
      equipment: 'Barbel & Bench',
      instructions: 'Berbaring datar di bench, genggam barbel sedikit lebih lebar dari bahu, turunkan perlahan ke dada tengah lalu dorong ke atas.',
      difficulty: ExerciseDifficulty.intermediate,
      defaultSets: 4,
      defaultReps: 8,
      defaultWeightKg: 40,
      defaultRestSeconds: 90,
    ),
    ExerciseDefinition(
      id: 'chest_dumbbell_fly',
      name: 'Dumbbell Chest Fly',
      muscleGroup: MuscleGroup.chest,
      equipment: 'Dumbbell & Bench',
      instructions: 'Buka lengan ke samping dengan siku sedikit menekuk hingga terasa regangan di dada, lalu pertemukan kembali di atas dada.',
      difficulty: ExerciseDifficulty.beginner,
      defaultSets: 3,
      defaultReps: 12,
      defaultWeightKg: 10,
      defaultRestSeconds: 60,
    ),
    ExerciseDefinition(
      id: 'chest_push_up',
      name: 'Push-Up',
      muscleGroup: MuscleGroup.chest,
      equipment: 'Tanpa Alat (Bodyweight)',
      instructions: 'Jaga garis tubuh lurus dari kepala hingga tumit, turunkan dada mendekati lantai lalu dorong kuat kembali ke atas.',
      difficulty: ExerciseDifficulty.beginner,
      defaultSets: 3,
      defaultReps: 15,
      defaultWeightKg: 0,
      defaultRestSeconds: 60,
    ),

    // Back
    ExerciseDefinition(
      id: 'back_barbell_row',
      name: 'Bent-Over Barbell Row',
      muscleGroup: MuscleGroup.back,
      equipment: 'Barbel',
      instructions: 'Condongkan tubuh sekitar 45 derajat dengan punggung netral, tarik barbel ke arah pusar lalu turunkan terkendali.',
      difficulty: ExerciseDifficulty.intermediate,
      defaultSets: 4,
      defaultReps: 10,
      defaultWeightKg: 35,
      defaultRestSeconds: 90,
    ),
    ExerciseDefinition(
      id: 'back_lat_pulldown',
      name: 'Lat Pulldown',
      muscleGroup: MuscleGroup.back,
      equipment: 'Mesin Cable',
      instructions: 'Tarik palang ke arah dada atas sambil menurunkan bahu dan merapatkan tulang belikat.',
      difficulty: ExerciseDifficulty.beginner,
      defaultSets: 3,
      defaultReps: 12,
      defaultWeightKg: 35,
      defaultRestSeconds: 60,
    ),
    ExerciseDefinition(
      id: 'back_pull_up',
      name: 'Pull-Up',
      muscleGroup: MuscleGroup.back,
      equipment: 'Pull-Up Bar',
      instructions: 'Gantung dengan genggaman overhand lebih lebar dari bahu, tarik tubuh hingga dagu melewati palang.',
      difficulty: ExerciseDifficulty.advanced,
      defaultSets: 3,
      defaultReps: 8,
      defaultWeightKg: 0,
      defaultRestSeconds: 90,
    ),

    // Shoulders
    ExerciseDefinition(
      id: 'shoulders_ohp',
      name: 'Overhead Dumbbell Press',
      muscleGroup: MuscleGroup.shoulders,
      equipment: 'Dumbbell',
      instructions: 'Dorong dumbbell dari sejajar bahu ke atas kepala tanpa melengkungkan punggung bawah.',
      difficulty: ExerciseDifficulty.intermediate,
      defaultSets: 3,
      defaultReps: 10,
      defaultWeightKg: 14,
      defaultRestSeconds: 75,
    ),
    ExerciseDefinition(
      id: 'shoulders_lateral_raise',
      name: 'Dumbbell Lateral Raise',
      muscleGroup: MuscleGroup.shoulders,
      equipment: 'Dumbbell',
      instructions: 'Angkat dumbbell ke samping hingga sejajar bahu dengan kontrol penuh, hindari mengayun pinggul.',
      difficulty: ExerciseDifficulty.beginner,
      defaultSets: 3,
      defaultReps: 15,
      defaultWeightKg: 6,
      defaultRestSeconds: 45,
    ),
    ExerciseDefinition(
      id: 'shoulders_face_pull',
      name: 'Cable Face Pull',
      muscleGroup: MuscleGroup.shoulders,
      equipment: 'Mesin Cable (Rope)',
      instructions: 'Tarik tali ke arah dahi sambil memutar bahu ke luar untuk melatih deltoid belakang.',
      difficulty: ExerciseDifficulty.beginner,
      defaultSets: 3,
      defaultReps: 15,
      defaultWeightKg: 15,
      defaultRestSeconds: 60,
    ),

    // Biceps
    ExerciseDefinition(
      id: 'biceps_barbell_curl',
      name: 'Barbell Bicep Curl',
      muscleGroup: MuscleGroup.biceps,
      equipment: 'Barbel / EZ Bar',
      instructions: 'Jaga siku tetap rapat di sisi tubuh, tekuk lengan membawa beban ke arah bahu lalu turunkan perlahan.',
      difficulty: ExerciseDifficulty.beginner,
      defaultSets: 3,
      defaultReps: 12,
      defaultWeightKg: 20,
      defaultRestSeconds: 60,
    ),
    ExerciseDefinition(
      id: 'biceps_hammer_curl',
      name: 'Dumbbell Hammer Curl',
      muscleGroup: MuscleGroup.biceps,
      equipment: 'Dumbbell',
      instructions: 'Pegang dumbbell dengan telapak tangan saling berhadapan dan angkat bergantian atau bersamaan.',
      difficulty: ExerciseDifficulty.beginner,
      defaultSets: 3,
      defaultReps: 12,
      defaultWeightKg: 10,
      defaultRestSeconds: 60,
    ),

    // Triceps
    ExerciseDefinition(
      id: 'triceps_rope_pushdown',
      name: 'Tricep Rope Pushdown',
      muscleGroup: MuscleGroup.triceps,
      equipment: 'Mesin Cable (Rope)',
      instructions: 'Kunci siku di sisi tubuh, dorong tali ke bawah hingga lengan lurus sempurna dan kontraksikan triceps.',
      difficulty: ExerciseDifficulty.beginner,
      defaultSets: 3,
      defaultReps: 12,
      defaultWeightKg: 18,
      defaultRestSeconds: 60,
    ),
    ExerciseDefinition(
      id: 'triceps_dips',
      name: 'Bench / Parallel Dips',
      muscleGroup: MuscleGroup.triceps,
      equipment: 'Bench / Dip Bar',
      instructions: 'Turunkan tubuh dengan menekuk siku hingga sekitar 90 derajat, lalu dorong kembali ke posisi awal.',
      difficulty: ExerciseDifficulty.intermediate,
      defaultSets: 3,
      defaultReps: 10,
      defaultWeightKg: 0,
      defaultRestSeconds: 75,
    ),

    // Legs
    ExerciseDefinition(
      id: 'legs_squat',
      name: 'Barbell Back Squat',
      muscleGroup: MuscleGroup.legs,
      equipment: 'Barbel & Squat Rack',
      instructions: 'Posisikan kaki selebar bahu, turunkan pinggul seperti duduk dengan dada tegap hingga paha sejajar lantai, lalu dorong naik.',
      difficulty: ExerciseDifficulty.intermediate,
      defaultSets: 4,
      defaultReps: 8,
      defaultWeightKg: 50,
      defaultRestSeconds: 120,
    ),
    ExerciseDefinition(
      id: 'legs_rdl',
      name: 'Romanian Deadlift',
      muscleGroup: MuscleGroup.legs,
      equipment: 'Barbel / Dumbbell',
      instructions: 'Dorong pinggul ke belakang dengan lutut sedikit menekuk dan punggung lurus hingga terasa tarikan di hamstring.',
      difficulty: ExerciseDifficulty.intermediate,
      defaultSets: 3,
      defaultReps: 10,
      defaultWeightKg: 40,
      defaultRestSeconds: 90,
    ),
    ExerciseDefinition(
      id: 'legs_lunges',
      name: 'Walking Dumbbell Lunges',
      muscleGroup: MuscleGroup.legs,
      equipment: 'Dumbbell',
      instructions: 'Langkahkan satu kaki ke depan dan turunkan kedua lutut hingga membentuk sudut 90 derajat secara bergantian.',
      difficulty: ExerciseDifficulty.beginner,
      defaultSets: 3,
      defaultReps: 12,
      defaultWeightKg: 10,
      defaultRestSeconds: 60,
    ),

    // Core
    ExerciseDefinition(
      id: 'core_plank',
      name: 'Forearm Plank',
      muscleGroup: MuscleGroup.core,
      equipment: 'Matras',
      instructions: 'Tahan posisi tubuh lurus bertumpu pada lengan bawah dan ujung kaki, kencangkan otot perut dan glutes.',
      difficulty: ExerciseDifficulty.beginner,
      defaultSets: 3,
      defaultReps: 45,
      defaultWeightKg: 0,
      defaultRestSeconds: 45,
    ),
    ExerciseDefinition(
      id: 'core_cable_crunch',
      name: 'Cable Crunch',
      muscleGroup: MuscleGroup.core,
      equipment: 'Mesin Cable',
      instructions: 'Berlutut di depan cable, pegang tali di samping kepala, dan tekuk tulang belakang mengarahkan siku ke lutut.',
      difficulty: ExerciseDifficulty.intermediate,
      defaultSets: 3,
      defaultReps: 15,
      defaultWeightKg: 25,
      defaultRestSeconds: 45,
    ),
    ExerciseDefinition(
      id: 'core_russian_twist',
      name: 'Weighted Russian Twist',
      muscleGroup: MuscleGroup.core,
      equipment: 'Dumbbell / Plate',
      instructions: 'Duduk dengan punggung sedikit condong ke belakang, putar torso ke kanan dan kiri dengan kontrol otot perut.',
      difficulty: ExerciseDifficulty.beginner,
      defaultSets: 3,
      defaultReps: 20,
      defaultWeightKg: 5,
      defaultRestSeconds: 45,
    ),
  ];

  static List<ExerciseDefinition> filter({
    MuscleGroup? group,
    String query = '',
  }) {
    final normalized = query.trim().toLowerCase();
    return exercises.where((ex) {
      if (group != null && ex.muscleGroup != group) return false;
      if (normalized.isEmpty) return true;
      return ex.name.toLowerCase().contains(normalized) ||
          ex.equipment.toLowerCase().contains(normalized) ||
          ex.muscleGroup.label.toLowerCase().contains(normalized);
    }).toList();
  }
}
