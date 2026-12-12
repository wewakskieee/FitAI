import 'package:material_ui/material_ui.dart';

import '../models/activity_record.dart';
import '../models/energy_estimate.dart';
import '../models/food_entry.dart';
import '../models/user_profile.dart';
import '../services/date_formatter.dart';
import '../theme/fitai_theme.dart';
import 'design_system/fitai_components.dart';

/// Shared avatar color choices for user profile customization.
class AvatarPalette {
  const AvatarPalette._();

  static const colors = <Color>[
    Color(0xFF86B82E), // FitAI Primary Dark
    Color(0xFF2563EB), // Cobalt Blue
    Color(0xFFEA580C), // Athletic Orange
    Color(0xFF7C3AED), // Indigo Violet
    Color(0xFF059669), // Emerald
    Color(0xFFDB2777), // Berry
  ];

  static Color colorAt(int index) {
    if (colors.isEmpty) return FitAiColors.primaryDark;
    return colors[index.abs() % colors.length];
  }
}

/// Header showing time-based greeting, user name, profile avatar, and today's date.
class DashboardHeaderCard extends StatelessWidget {
  const DashboardHeaderCard({
    super.key,
    required this.now,
    required this.profile,
    required this.onProfileTap,
  });

  final DateTime now;
  final UserProfile? profile;
  final VoidCallback onProfileTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final greeting = DateFormatter.greetingForTime(now);
    final dateText = DateFormatter.formatFullDate(now);
    final displayName = profile?.name ?? 'Pengguna Baru';
    final avatarBg = profile != null
        ? AvatarPalette.colorAt(profile!.avatarColorIndex)
        : FitAiColors.surfaceElevated;

    return FitnessCard(
      padding: const EdgeInsets.all(18),
      gradient: const LinearGradient(
        colors: [FitAiColors.surfaceElevated, FitAiColors.surface],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
      borderColor: FitAiColors.primary.withValues(alpha: 0.28),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  dateText,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: FitAiColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$greeting,',
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: FitAiColors.primary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  displayName,
                  style: theme.textTheme.headlineSmall,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 10),
                InkWell(
                  onTap: onProfileTap,
                  borderRadius: BorderRadius.circular(FitAiRadius.pill),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: FitAiColors.background.withValues(alpha: 0.75),
                      borderRadius: BorderRadius.circular(FitAiRadius.pill),
                      border: Border.all(color: FitAiColors.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          profile == null
                              ? Icons.person_add_alt_1_outlined
                              : Icons.manage_accounts_outlined,
                          size: 15,
                          color: FitAiColors.primary,
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            profile == null
                                ? 'Lengkapi Profil'
                                : '${profile!.fitnessGoal.label} • Edit Profil',
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: FitAiColors.primary,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          InkWell(
            key: const Key('header_profile_avatar'),
            onTap: onProfileTap,
            customBorder: const CircleBorder(),
            child: Semantics(
              button: true,
              label: profile == null
                  ? 'Buat profil'
                  : 'Buka profil $displayName',
              child: Container(
                padding: const EdgeInsets.all(2.5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: FitAiColors.primary.withValues(alpha: 0.65),
                    width: 2,
                  ),
                ),
                child: CircleAvatar(
                  radius: 28,
                  backgroundColor: avatarBg,
                  child: profile == null
                      ? const Icon(
                          Icons.person_outline_rounded,
                          color: FitAiColors.primary,
                          size: 28,
                        )
                      : Text(
                          profile!.initials,
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Banner shown when no profile has been saved yet.
class NewUserProfilePromptCard extends StatelessWidget {
  const NewUserProfilePromptCard({super.key, required this.onCreateProfile});

  final VoidCallback onCreateProfile;

  @override
  Widget build(BuildContext context) {
    return EmptyState(
      icon: Icons.waving_hand_outlined,
      title: 'Selamat datang di ${FitAiTheme.brandName}!',
      message: 'Belum ada profil tersimpan. Buat profil Anda untuk menghitung estimasi BMR, TDEE, dan target nutrisi harian secara personal.',
      actionLabel: 'Buat Profil Sekarang',
      onAction: onCreateProfile,
    );
  }
}

/// Quick actions section linking directly to functional features.
class QuickActionsSection extends StatelessWidget {
  const QuickActionsSection({
    super.key,
    required this.onStartRunning,
    required this.onStartWorkout,
    required this.onAddFood,
    required this.onAskAiCoach,
  });

  final VoidCallback onStartRunning;
  final VoidCallback onStartWorkout;
  final VoidCallback onAddFood;
  final VoidCallback onAskAiCoach;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SectionHeader(title: 'Aksi Cepat'),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.35,
          children: [
            _QuickActionTile(
              key: const Key('qa_start_running'),
              icon: Icons.directions_run_rounded,
              label: 'Mulai Lari',
              accentColor: FitAiColors.primary,
              onTap: onStartRunning,
            ),
            _QuickActionTile(
              key: const Key('qa_start_workout'),
              icon: Icons.fitness_center_rounded,
              label: 'Mulai Latihan',
              accentColor: const Color(0xFFFB923C),
              onTap: onStartWorkout,
            ),
            _QuickActionTile(
              key: const Key('qa_add_food'),
              icon: Icons.restaurant_rounded,
              label: 'Tambah Makanan',
              accentColor: FitAiColors.info,
              onTap: onAddFood,
            ),
            _QuickActionTile(
              key: const Key('qa_ask_ai_coach'),
              icon: Icons.auto_awesome_rounded,
              label: 'Tanya AI Coach',
              accentColor: FitAiColors.success,
              onTap: onAskAiCoach,
            ),
          ],
        ),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  const _QuickActionTile({
    super.key,
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final Color accentColor;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return FitnessCard(
      elevated: true,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      borderColor: accentColor.withValues(alpha: 0.35),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accentColor.withValues(alpha: 0.16),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: accentColor, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                fontWeight: FontWeight.w700,
                color: FitAiColors.textPrimary,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ),
    );
  }
}

/// Daily Activity Summary derived strictly from today's logged sessions.
class DailyActivitySummaryCard extends StatelessWidget {
  const DailyActivitySummaryCard({
    super.key,
    required this.summary,
    required this.onStartRunning,
    required this.onStartWorkout,
  });

  final DailyActivitySummary summary;
  final VoidCallback onStartRunning;
  final VoidCallback onStartWorkout;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasAnyToday = summary.totalSessionCount > 0;

    return FitnessCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Ringkasan Aktivitas Harian',
            subtitle: 'Data aktual tercatat hari ini',
          ),
          const SizedBox(height: 12),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 10,
            crossAxisSpacing: 10,
            childAspectRatio: 1.85,
            children: [
              StatCard(
                icon: Icons.local_fire_department_outlined,
                iconColor: const Color(0xFFFB923C),
                label: 'Kalori Terbakar',
                value: '${summary.totalCaloriesBurned} kkal',
              ),
              StatCard(
                icon: Icons.route_outlined,
                iconColor: FitAiColors.primary,
                label: 'Jarak Lari',
                value:
                    '${summary.totalRunningDistanceKm.toStringAsFixed(2)} km',
              ),
              StatCard(
                icon: Icons.timer_outlined,
                iconColor: FitAiColors.info,
                label: 'Durasi Latihan',
                value: '${summary.totalDurationMinutes} mnt',
              ),
              StatCard(
                icon: Icons.fitness_center_outlined,
                iconColor: FitAiColors.success,
                label: 'Sesi Workout',
                value: '${summary.workoutSessionCount} sesi',
              ),
            ],
          ),
          if (!hasAnyToday) ...[
            const SizedBox(height: 12),
            FitnessCard(
              elevated: true,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  const Icon(
                    Icons.directions_walk_outlined,
                    size: 18,
                    color: FitAiColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Belum ada aktivitas tercatat hari ini.',
                      style: theme.textTheme.bodySmall,
                    ),
                  ),
                  TextButton(
                    onPressed: onStartRunning,
                    child: const Text('Lari'),
                  ),
                  TextButton(
                    onPressed: onStartWorkout,
                    child: const Text('Latihan'),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Daily Nutrition section showing calories in, target calories, and macros.
class DailyNutritionCard extends StatelessWidget {
  const DailyNutritionCard({
    super.key,
    required this.nutrition,
    required this.todayFoodEntries,
    required this.estimate,
    required this.onAddFood,
    required this.onEditFood,
    required this.onDeleteFood,
    required this.onSetupProfile,
  });

  final DailyNutritionSummary nutrition;
  final List<FoodEntry> todayFoodEntries;
  final EnergyCalculationResult? estimate;
  final VoidCallback onAddFood;
  final ValueChanged<FoodEntry> onEditFood;
  final ValueChanged<String> onDeleteFood;
  final VoidCallback onSetupProfile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final targetKcal = estimate?.targetCaloriesKcal;

    return FitnessCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Ringkasan Nutrisi Harian',
            actionLabel: 'Tambah',
            actionIcon: Icons.add_rounded,
            onAction: onAddFood,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: FitnessCard(
                  elevated: true,
                  padding: const EdgeInsets.all(12),
                  child: MetricDisplay(
                    label: 'Kalori Masuk',
                    value: '${nutrition.totalCaloriesIn}',
                    unit: 'kkal',
                    accentColor: FitAiColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: FitnessCard(
                  elevated: true,
                  padding: const EdgeInsets.all(12),
                  onTap: targetKcal == null ? onSetupProfile : null,
                  child: MetricDisplay(
                    label: 'Target Kalori (Estimasi)',
                    value: targetKcal != null ? '$targetKcal' : 'Atur profil',
                    unit: targetKcal != null ? 'kkal' : null,
                    accentColor: targetKcal != null
                        ? FitAiColors.primary
                        : FitAiColors.warning,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _MacroPill(
                  label: 'Protein',
                  actual: nutrition.totalProteinGrams,
                  target: estimate?.proteinTargetGrams,
                  color: FitAiColors.info,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MacroPill(
                  label: 'Karbohidrat',
                  actual: nutrition.totalCarbsGrams,
                  target: estimate?.carbsTargetGrams,
                  color: const Color(0xFFFB923C),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _MacroPill(
                  label: 'Lemak',
                  actual: nutrition.totalFatGrams,
                  target: estimate?.fatTargetGrams,
                  color: FitAiColors.primary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (todayFoodEntries.isEmpty)
            FitnessCard(
              elevated: true,
              padding: const EdgeInsets.all(12),
              child: Text(
                'Belum ada makanan dicatat hari ini. Tekan "Tambah Makanan" untuk mencatat asupan.',
                style: theme.textTheme.bodySmall,
              ),
            )
          else
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Asupan Hari Ini (${todayFoodEntries.length})',
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: FitAiColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                ...todayFoodEntries
                    .take(4)
                    .map(
                      (entry) => Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: FitnessCard(
                          elevated: true,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          onTap: () => onEditFood(entry),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.foodName,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            fontWeight: FontWeight.w600,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '${entry.mealCategory.label} (${entry.servingSize}) • P ${entry.protein.toStringAsFixed(0)}g • K ${entry.carbohydrates.toStringAsFixed(0)}g • L ${entry.fat.toStringAsFixed(0)}g',
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                '${entry.calories} kkal',
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color: FitAiColors.primary,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              IconButton(
                                tooltip: 'Hapus makanan',
                                icon: const Icon(
                                  Icons.delete_outline,
                                  size: 18,
                                  color: FitAiColors.textSecondary,
                                ),
                                onPressed: () => onDeleteFood(entry.id),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
              ],
            ),
        ],
      ),
    );
  }
}

class _MacroPill extends StatelessWidget {
  const _MacroPill({
    required this.label,
    required this.actual,
    required this.target,
    required this.color,
  });

  final String label;
  final double actual;
  final int? target;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final actualText = actual % 1 == 0
        ? actual.toInt().toString()
        : actual.toStringAsFixed(1);
    final progress = (target != null && target! > 0)
        ? (actual / target!).clamp(0.0, 1.0)
        : 0.0;

    return FitnessCard(
      elevated: true,
      padding: const EdgeInsets.all(10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: FitAiColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            target != null ? '${actualText}g / ${target}g' : '${actualText}g',
            style: theme.textTheme.labelMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: FitAiColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 6),
          ProgressBar(
            progress: progress,
            color: color,
            height: 5,
            showPercentage: false,
          ),
        ],
      ),
    );
  }
}

/// Fitness Goals card showing daily targets, progress rings/bars, and transparent energy details.
class FitnessGoalsCard extends StatelessWidget {
  const FitnessGoalsCard({
    super.key,
    required this.profile,
    required this.estimate,
    required this.activitySummary,
    required this.nutritionSummary,
    required this.activityProgress,
    required this.nutritionProgress,
    required this.onChangeGoal,
    required this.onShowCalculation,
    required this.onCreateProfile,
  });

  final UserProfile? profile;
  final EnergyCalculationResult? estimate;
  final DailyActivitySummary activitySummary;
  final DailyNutritionSummary nutritionSummary;
  final double activityProgress;
  final double nutritionProgress;
  final VoidCallback onChangeGoal;
  final VoidCallback onShowCalculation;
  final VoidCallback onCreateProfile;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return FitnessCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionHeader(
            title: 'Target Kebugaran',
            actionLabel: profile != null ? 'Ubah Target' : null,
            actionIcon: profile != null ? Icons.flag_outlined : null,
            onAction: profile != null ? onChangeGoal : null,
          ),
          if (profile == null || estimate == null) ...[
            const SizedBox(height: 8),
            Text(
              'Target harian dan estimasi kebutuhan energi (BMR/TDEE) akan dihitung otomatis setelah Anda membuat profil.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 12),
            SecondaryButton(
              label: 'Atur Profil & Target',
              icon: Icons.person_add_outlined,
              onPressed: onCreateProfile,
            ),
          ] else ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                Chip(
                  avatar: const Icon(
                    Icons.track_changes,
                    size: 16,
                    color: FitAiColors.primary,
                  ),
                  label: Text(profile!.fitnessGoal.label),
                  visualDensity: VisualDensity.compact,
                ),
                Chip(
                  avatar: const Icon(
                    Icons.monitor_weight_outlined,
                    size: 16,
                    color: FitAiColors.primary,
                  ),
                  label: Text(
                    'Berat ${profile!.weightKg.toStringAsFixed(1)} → ${profile!.targetWeightKg.toStringAsFixed(1)} kg',
                  ),
                  visualDensity: VisualDensity.compact,
                ),
              ],
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: FitnessCard(
                    elevated: true,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        ProgressRing(
                          progress: activityProgress,
                          color: FitAiColors.primary,
                          centerSubLabel: 'Aktivitas',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${activitySummary.totalDurationMinutes} / ${estimate!.dailyActiveMinutesTarget} mnt',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: FitAiColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FitnessCard(
                    elevated: true,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      children: [
                        ProgressRing(
                          progress: nutritionProgress,
                          color: FitAiColors.info,
                          centerSubLabel: 'Nutrisi',
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${nutritionSummary.totalCaloriesIn} / ${estimate!.targetCaloriesKcal} kkal',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: FitAiColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ProgressBar(
              title: 'Progres Aktivitas',
              detail:
                  '${activitySummary.totalDurationMinutes} / ${estimate!.dailyActiveMinutesTarget} mnt aktif',
              progress: activityProgress,
              color: FitAiColors.primary,
            ),
            const SizedBox(height: 12),
            ProgressBar(
              title: 'Progres Nutrisi',
              detail:
                  '${nutritionSummary.totalCaloriesIn} / ${estimate!.targetCaloriesKcal} kkal (estimasi target)',
              progress: nutritionProgress,
              color: FitAiColors.info,
            ),
            const SizedBox(height: 14),
            FitnessCard(
              elevated: true,
              padding: const EdgeInsets.all(12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Text(
                          'Estimasi Energi (BMR vs TDEE)',
                          style: theme.textTheme.labelLarge,
                        ),
                      ),
                      TextButton(
                        onPressed: onShowCalculation,
                        child: const Text('Detail Metode'),
                      ),
                    ],
                  ),
                  Text(
                    'BMR: ${estimate!.bmrKcal} kkal/hari • TDEE: ${estimate!.tdeeKcal} kkal/hari',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: FitAiColors.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Metode ${estimate!.methodName}. Estimasi matematis, bukan pengukuran medis atau kalori terbakar aktual.',
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Filter tabs for Recent Activities section.
enum ActivityHistoryFilter { all, running, workout }

/// Recent Activities card showing combined feed plus separate running & workout history.
class RecentActivitiesCard extends StatefulWidget {
  const RecentActivitiesCard({
    super.key,
    required this.now,
    required this.recentActivities,
    required this.runningSessions,
    required this.workoutSessions,
    required this.onStartRunning,
    required this.onStartWorkout,
    required this.onDeleteRunning,
    required this.onDeleteWorkout,
  });

  final DateTime now;
  final List<RecentActivityItem> recentActivities;
  final List<RunningSession> runningSessions;
  final List<WorkoutSession> workoutSessions;
  final VoidCallback onStartRunning;
  final VoidCallback onStartWorkout;
  final ValueChanged<String> onDeleteRunning;
  final ValueChanged<String> onDeleteWorkout;

  @override
  State<RecentActivitiesCard> createState() => _RecentActivitiesCardState();
}

class _RecentActivitiesCardState extends State<RecentActivitiesCard> {
  ActivityHistoryFilter _filter = ActivityHistoryFilter.all;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    final List<RecentActivityItem> visibleItems = switch (_filter) {
      ActivityHistoryFilter.all => widget.recentActivities,
      ActivityHistoryFilter.running =>
        widget.runningSessions.map(RecentActivityItem.fromRunning).toList(),
      ActivityHistoryFilter.workout =>
        widget.workoutSessions.map(RecentActivityItem.fromWorkout).toList(),
    };

    return FitnessCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Aktivitas Terbaru'),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            child: SegmentedButton<ActivityHistoryFilter>(
              segments: const [
                ButtonSegment(
                  value: ActivityHistoryFilter.all,
                  label: Text('Terbaru'),
                ),
                ButtonSegment(
                  value: ActivityHistoryFilter.running,
                  label: Text('Lari'),
                ),
                ButtonSegment(
                  value: ActivityHistoryFilter.workout,
                  label: Text('Latihan'),
                ),
              ],
              selected: {_filter},
              onSelectionChanged: (selection) {
                setState(() => _filter = selection.first);
              },
            ),
          ),
          const SizedBox(height: 12),
          if (visibleItems.isEmpty)
            _buildEmptyState(context)
          else
            Column(
              children: visibleItems.take(8).map((item) {
                final isRun = item.type == ActivityType.running;
                final accent = isRun
                    ? FitAiColors.primary
                    : const Color(0xFFFB923C);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FitnessCard(
                    elevated: true,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: accent.withValues(alpha: 0.14),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            isRun
                                ? Icons.directions_run_rounded
                                : Icons.fitness_center_rounded,
                            color: accent,
                            size: 20,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${item.subtitle} • ${item.durationMinutes} mnt • ${item.caloriesBurned} kkal',
                                style: theme.textTheme.bodySmall,
                              ),
                              Text(
                                DateFormatter.formatActivityTimestamp(
                                  item.timestamp,
                                  widget.now,
                                ),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: FitAiColors.textSecondary,
                                ),
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Hapus aktivitas',
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: FitAiColors.textSecondary,
                          ),
                          onPressed: () {
                            if (isRun) {
                              widget.onDeleteRunning(item.id);
                            } else {
                              widget.onDeleteWorkout(item.id);
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }

  Widget _buildEmptyState(BuildContext context) {
    final message = switch (_filter) {
      ActivityHistoryFilter.all =>
        'Belum ada riwayat lari atau latihan. Mulai sesi pertama Anda!',
      ActivityHistoryFilter.running => 'Belum ada riwayat lari tersimpan.',
      ActivityHistoryFilter.workout => 'Belum ada riwayat latihan tersimpan.',
    };

    return FitnessCard(
      elevated: true,
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          const Icon(
            Icons.history_toggle_off,
            size: 32,
            color: FitAiColors.textSecondary,
          ),
          const SizedBox(height: 8),
          Text(
            message,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              if (_filter != ActivityHistoryFilter.workout)
                SecondaryButton(
                  label: 'Mulai Lari',
                  icon: Icons.directions_run_rounded,
                  onPressed: widget.onStartRunning,
                ),
              if (_filter != ActivityHistoryFilter.running)
                SecondaryButton(
                  label: 'Mulai Latihan',
                  icon: Icons.fitness_center_rounded,
                  onPressed: widget.onStartWorkout,
                ),
            ],
          ),
        ],
      ),
    );
  }
}
