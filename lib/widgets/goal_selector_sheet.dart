import 'package:material_ui/material_ui.dart';

import '../models/fitness_goal.dart';
import '../providers/fitai_provider.dart';
import '../theme/fitai_theme.dart';
import 'design_system/fitai_components.dart';

/// Opens a modal bottom sheet allowing the user to update their [FitnessGoal] and target weight.
Future<void> showGoalSelectorSheet(BuildContext context) {
  final provider = FitAiScope.read(context);
  final profile = provider.profile;
  if (profile == null) {
    return Future.value();
  }
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (sheetContext) => _GoalSelectorSheet(
      initialGoal: profile.fitnessGoal,
      initialTargetWeightKg: profile.targetWeightKg,
      onSave: (goal, targetWeight) async {
        await provider.changeFitnessGoal(goal, targetWeightKg: targetWeight);
      },
    ),
  );
}

class _GoalSelectorSheet extends StatefulWidget {
  const _GoalSelectorSheet({
    required this.initialGoal,
    required this.initialTargetWeightKg,
    required this.onSave,
  });

  final FitnessGoal initialGoal;
  final double initialTargetWeightKg;
  final Future<void> Function(FitnessGoal goal, double targetWeightKg) onSave;

  @override
  State<_GoalSelectorSheet> createState() => _GoalSelectorSheetState();
}

class _GoalSelectorSheetState extends State<_GoalSelectorSheet> {
  late FitnessGoal _selectedGoal;
  late TextEditingController _targetWeightController;
  String? _weightError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _selectedGoal = widget.initialGoal;
    _targetWeightController = TextEditingController(
      text: widget.initialTargetWeightKg.toStringAsFixed(1),
    );
  }

  @override
  void dispose() {
    _targetWeightController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final parsed = double.tryParse(
      _targetWeightController.text.trim().replaceAll(',', '.'),
    );
    if (parsed == null || parsed < 25 || parsed > 300) {
      setState(() {
        _weightError = 'Masukkan target berat antara 25–300 kg';
      });
      return;
    }

    setState(() {
      _weightError = null;
      _saving = true;
    });

    await widget.onSave(_selectedGoal, parsed);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(bottom: bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Ubah Target Kebugaran',
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Target kalori, makro, dan durasi aktivitas harian akan otomatis disesuaikan.',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 16),
                    ...FitnessGoal.values.map((goal) {
                      final selected = goal == _selectedGoal;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: FitnessCard(
                          elevated: selected,
                          padding: const EdgeInsets.all(12),
                          borderColor: selected
                              ? FitAiColors.primary
                              : FitAiColors.border,
                          onTap: () => setState(() => _selectedGoal = goal),
                          child: Row(
                            children: [
                              Icon(
                                selected
                                    ? Icons.radio_button_checked
                                    : Icons.radio_button_off,
                                color: selected
                                    ? FitAiColors.primary
                                    : FitAiColors.textSecondary,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      goal.label,
                                      style: theme.textTheme.titleSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w700,
                                            color: selected
                                                ? FitAiColors.primary
                                                : FitAiColors.textPrimary,
                                          ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      goal.description,
                                      style: theme.textTheme.bodySmall,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 12),
                    InputField(
                      controller: _targetWeightController,
                      label: 'Target Berat Badan (kg)',
                      errorText: _weightError,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      prefixIcon: Icons.monitor_weight_outlined,
                    ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
              child: PrimaryButton(
                label: _saving ? 'Menyimpan...' : 'Simpan Target',
                icon: Icons.check_rounded,
                isLoading: _saving,
                onPressed: _submit,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
