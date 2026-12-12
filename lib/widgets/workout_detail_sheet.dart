import 'package:material_ui/material_ui.dart';

import '../models/activity_record.dart';
import '../services/date_formatter.dart';
import '../theme/fitai_theme.dart';
import 'design_system/fitai_components.dart';

/// Opens a modal bottom sheet inspecting full details of a saved [WorkoutSession].
Future<void> showWorkoutDetailSheet(
  BuildContext context, {
  required WorkoutSession session,
  required DateTime now,
  required Future<void> Function() onDelete,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => _WorkoutDetailSheet(
      session: session,
      now: now,
      onDelete: () async {
        await onDelete();
        if (sheetContext.mounted) {
          Navigator.of(sheetContext).pop();
        }
      },
    ),
  );
}

class _WorkoutDetailSheet extends StatelessWidget {
  const _WorkoutDetailSheet({
    required this.session,
    required this.now,
    required this.onDelete,
  });

  final WorkoutSession session;
  final DateTime now;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(session.workoutName, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              '${session.category.label} • ${DateFormatter.formatActivityTimestamp(session.startTime, now)}',
              style: theme.textTheme.bodySmall?.copyWith(
                color: FitAiColors.primary,
              ),
            ),
            const SizedBox(height: 16),
            GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              childAspectRatio: 2.0,
              children: [
                StatCard(
                  label: 'Durasi',
                  value: '${session.durationMinutes} mnt',
                  icon: Icons.timer_outlined,
                  iconColor: FitAiColors.info,
                ),
                StatCard(
                  label: 'Kalori (Estimasi)',
                  value: '${session.caloriesBurned} kkal',
                  icon: Icons.local_fire_department_outlined,
                  iconColor: const Color(0xFFFB923C),
                ),
                StatCard(
                  label: 'Total Set & Reps',
                  value: '${session.totalSets} set • ${session.totalReps} reps',
                  icon: Icons.repeat_rounded,
                  iconColor: FitAiColors.primary,
                ),
                StatCard(
                  label: 'Total Volume',
                  value: '${session.totalVolume.toStringAsFixed(0)} kg',
                  icon: Icons.fitness_center_rounded,
                  iconColor: FitAiColors.success,
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              'Rincian Gerakan (${session.exerciseDetails.length})',
              style: theme.textTheme.titleSmall,
            ),
            const SizedBox(height: 8),
            if (session.exerciseDetails.isEmpty)
              FitnessCard(
                elevated: true,
                child: Text(
                  'Tidak ada rincian gerakan individual pada sesi ini.',
                  style: theme.textTheme.bodySmall,
                ),
              )
            else
              ...session.exerciseDetails.map(
                (ex) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FitnessCard(
                    elevated: true,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ex.exerciseName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${ex.sets} set × ${ex.reps} reps × ${ex.weightKg.toStringAsFixed(1)} kg • Istirahat ${ex.restSeconds} dtk',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${ex.volume.toStringAsFixed(0)} kg',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: FitAiColors.primary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (session.notes != null && session.notes!.isNotEmpty) ...[
              const SizedBox(height: 10),
              Text('Catatan', style: theme.textTheme.titleSmall),
              const SizedBox(height: 4),
              Text(session.notes!, style: theme.textTheme.bodySmall),
            ],
            const SizedBox(height: 18),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                key: const Key('delete_workout_detail_button'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: FitAiColors.error,
                  side: const BorderSide(color: FitAiColors.error),
                  minimumSize: const Size(0, 46),
                ),
                onPressed: onDelete,
                icon: const Icon(Icons.delete_outline),
                label: const Text('Hapus Sesi Latihan'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
