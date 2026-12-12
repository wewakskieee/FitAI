import 'package:material_ui/material_ui.dart';

import '../models/energy_estimate.dart';
import '../theme/fitai_theme.dart';
import 'design_system/fitai_components.dart';

/// Shows a modal bottom sheet explaining BMR, TDEE, method, and disclaimer transparently.
Future<void> showEnergyCalculationSheet(
  BuildContext context,
  EnergyCalculationResult estimate,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => EnergyCalculationSheet(estimate: estimate),
  );
}

class EnergyCalculationSheet extends StatelessWidget {
  const EnergyCalculationSheet({super.key, required this.estimate});

  final EnergyCalculationResult estimate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Transparansi Perhitungan Energi',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 4),
            Text(
              'Metode: ${estimate.methodName}',
              style: theme.textTheme.bodyMedium?.copyWith(
                color: FitAiColors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: StatCard(
                    label: 'Estimasi BMR',
                    value: '${estimate.bmrKcal} kkal',
                    subtitle: 'Energi istirahat dasar',
                    icon: Icons.bedtime_outlined,
                    iconColor: FitAiColors.info,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: StatCard(
                    label: 'Estimasi TDEE',
                    value: '${estimate.tdeeKcal} kkal',
                    subtitle: 'Termasuk aktivitas',
                    icon: Icons.bolt_rounded,
                    iconColor: FitAiColors.primary,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            FitnessCard(
              elevated: true,
              borderColor: FitAiColors.primary.withValues(alpha: 0.35),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Target Asupan Harian (${estimate.goal.label})',
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: FitAiColors.primary,
                    ),
                  ),
                  const SizedBox(height: 6),
                  MetricDisplay(
                    label: 'Estimasi Target',
                    value: '${estimate.targetCaloriesKcal}',
                    unit: 'kkal/hari',
                    accentColor: FitAiColors.primary,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    estimate.goalAdjustmentExplanation,
                    style: theme.textTheme.bodySmall,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            _SectionBlock(
              title: 'Perbedaan BMR vs TDEE',
              body: estimate.bmrVsTdeeNote,
            ),
            const SizedBox(height: 12),
            _SectionBlock(
              title: 'Rumus BMR yang Digunakan',
              body: estimate.bmrFormulaExplanation,
            ),
            const SizedBox(height: 12),
            _SectionBlock(
              title: 'Rumus TDEE yang Digunakan',
              body: estimate.tdeeFormulaExplanation,
            ),
            const SizedBox(height: 16),
            FitnessCard(
              elevated: true,
              borderColor: FitAiColors.error.withValues(alpha: 0.45),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    color: FitAiColors.error,
                    size: 20,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Catatan Penting (Bukan Pengukuran Medis)',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: FitAiColors.error,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${estimate.medicalDisclaimer} Estimasi ini tidak sama dengan kalori terbakar aktual yang tercatat dari sesi latihan Anda.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionBlock extends StatelessWidget {
  const _SectionBlock({required this.title, required this.body});

  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: theme.textTheme.labelLarge?.copyWith(
            color: FitAiColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(body, style: theme.textTheme.bodySmall?.copyWith(height: 1.45)),
      ],
    );
  }
}
