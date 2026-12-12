import 'package:material_ui/material_ui.dart';

import '../models/activity_record.dart';
import '../models/exercise_library.dart';
import '../theme/fitai_theme.dart';
import 'design_system/fitai_components.dart';

/// Opens a modal sheet to browse the 7-muscle-group Exercise Library and pick an exercise.
Future<WorkoutExercise?> showExercisePickerSheet(
  BuildContext context, {
  required String sessionId,
}) {
  return showModalBottomSheet<WorkoutExercise>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    builder: (context) => _ExercisePickerSheet(sessionId: sessionId),
  );
}

/// Opens a dialog to configure sets, reps, weight (kg), and rest seconds for [exercise].
Future<WorkoutExercise?> showConfigureExerciseDialog(
  BuildContext context, {
  required ExerciseDefinition exercise,
  required String sessionId,
}) {
  return showDialog<WorkoutExercise>(
    context: context,
    builder: (dialogContext) =>
        _ConfigureExerciseDialog(exercise: exercise, sessionId: sessionId),
  );
}

class _ConfigureExerciseDialog extends StatefulWidget {
  const _ConfigureExerciseDialog({
    required this.exercise,
    required this.sessionId,
  });

  final ExerciseDefinition exercise;
  final String sessionId;

  @override
  State<_ConfigureExerciseDialog> createState() =>
      _ConfigureExerciseDialogState();
}

class _ConfigureExerciseDialogState extends State<_ConfigureExerciseDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _setsController;
  late final TextEditingController _repsController;
  late final TextEditingController _weightController;
  late final TextEditingController _restController;

  @override
  void initState() {
    super.initState();
    _setsController = TextEditingController(
      text: widget.exercise.defaultSets.toString(),
    );
    _repsController = TextEditingController(
      text: widget.exercise.defaultReps.toString(),
    );
    _weightController = TextEditingController(
      text: widget.exercise.defaultWeightKg.toStringAsFixed(1),
    );
    _restController = TextEditingController(
      text: widget.exercise.defaultRestSeconds.toString(),
    );
  }

  @override
  void dispose() {
    _setsController.dispose();
    _repsController.dispose();
    _weightController.dispose();
    _restController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final exercise = widget.exercise;
    return AlertDialog(
      backgroundColor: FitAiColors.surface,
      title: Text(exercise.name),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${exercise.muscleGroup.label} • ${exercise.equipment} • ${exercise.difficulty.label}',
                style: Theme.of(context).textTheme.bodySmall
                    ?.copyWith(color: FitAiColors.primary),
              ),
              const SizedBox(height: 8),
              Text(
                exercise.instructions,
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('ex_sets_field'),
                      controller: _setsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Set'),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        return (n == null || n <= 0 || n > 50) ? '1–50' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      key: const Key('ex_reps_field'),
                      controller: _repsController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(labelText: 'Reps'),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        return (n == null || n <= 0 || n > 200)
                            ? '1–200'
                            : null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: TextFormField(
                      key: const Key('ex_weight_field'),
                      controller: _weightController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Beban (kg)',
                      ),
                      validator: (v) {
                        final n = double.tryParse(
                          (v ?? '').trim().replaceAll(',', '.'),
                        );
                        return (n == null || n < 0 || n > 500) ? '0–500' : null;
                      },
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      key: const Key('ex_rest_field'),
                      controller: _restController,
                      keyboardType: TextInputType.number,
                      decoration: const InputDecoration(
                        labelText: 'Istirahat (dtk)',
                      ),
                      validator: (v) {
                        final n = int.tryParse(v?.trim() ?? '');
                        return (n == null || n < 0 || n > 600) ? '0–600' : null;
                      },
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Batal'),
        ),
        FilledButton(
          key: const Key('confirm_add_exercise_button'),
          onPressed: () {
            if (!(_formKey.currentState?.validate() ?? false)) return;
            final sets = int.parse(_setsController.text.trim());
            final reps = int.parse(_repsController.text.trim());
            final weight = double.parse(
              _weightController.text.trim().replaceAll(',', '.'),
            );
            final rest = int.parse(_restController.text.trim());
            Navigator.of(context).pop(
              WorkoutExercise(
                id: 'ex_${DateTime.now().microsecondsSinceEpoch}',
                sessionId: widget.sessionId,
                exerciseName: exercise.name,
                sets: sets,
                reps: reps,
                weightKg: weight,
                restSeconds: rest,
              ),
            );
          },
          child: const Text('Tambahkan'),
        ),
      ],
    );
  }
}

class _ExercisePickerSheet extends StatefulWidget {
  const _ExercisePickerSheet({required this.sessionId});

  final String sessionId;

  @override
  State<_ExercisePickerSheet> createState() => _ExercisePickerSheetState();
}

class _ExercisePickerSheetState extends State<_ExercisePickerSheet> {
  MuscleGroup? _selectedGroup;
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = ExerciseLibrary.filter(group: _selectedGroup, query: _query);

    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.82,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Text(
                'Pustaka Latihan (7 Kelompok Otot)',
                style: theme.textTheme.titleLarge,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: TextField(
                decoration: const InputDecoration(
                  hintText: 'Cari nama gerakan atau alat...',
                  prefixIcon: Icon(Icons.search_rounded),
                  isDense: true,
                ),
                onChanged: (v) => setState(() => _query = v),
              ),
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: const Text('Semua'),
                      selected: _selectedGroup == null,
                      onSelected: (_) => setState(() => _selectedGroup = null),
                    ),
                  ),
                  ...MuscleGroup.values.map((group) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(group.label),
                        selected: _selectedGroup == group,
                        onSelected: (_) =>
                            setState(() => _selectedGroup = group),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Expanded(
              child: items.isEmpty
                  ? const Padding(
                      padding: EdgeInsets.all(20),
                      child: EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'Latihan tidak ditemukan',
                        message: 'Coba ubah kata kunci pencarian atau pilih kelompok otot lain.',
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                      itemCount: items.length,
                      itemBuilder: (context, index) {
                        final ex = items[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: FitnessCard(
                            elevated: true,
                            onTap: () async {
                              final configured =
                                  await showConfigureExerciseDialog(
                                    context,
                                    exercise: ex,
                                    sessionId: widget.sessionId,
                                  );
                              if (configured != null && context.mounted) {
                                Navigator.of(context).pop(configured);
                              }
                            },
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        ex.name,
                                        style: theme.textTheme.titleSmall
                                            ?.copyWith(
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 3,
                                      ),
                                      decoration: BoxDecoration(
                                        color: FitAiColors.primary.withValues(
                                          alpha: 0.14,
                                        ),
                                        borderRadius: BorderRadius.circular(
                                          FitAiRadius.pill,
                                        ),
                                      ),
                                      child: Text(
                                        ex.difficulty.label,
                                        style: theme.textTheme.labelSmall
                                            ?.copyWith(
                                              color: FitAiColors.primary,
                                              fontWeight: FontWeight.w700,
                                            ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  '${ex.muscleGroup.label} • ${ex.equipment}',
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: FitAiColors.textSecondary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  ex.instructions,
                                  style: theme.textTheme.bodySmall,
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
