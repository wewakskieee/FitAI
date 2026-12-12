import 'package:material_ui/material_ui.dart';

import '../models/energy_estimate.dart';
import '../models/fitness_goal.dart';
import '../models/user_profile.dart';
import '../providers/fitai_provider.dart';
import '../services/energy_calculator.dart';
import '../theme/fitai_theme.dart';
import '../widgets/dashboard_cards.dart';
import '../widgets/design_system/fitai_components.dart';
import '../widgets/energy_calculation_sheet.dart';

/// Screen for creating or editing the user's FitAI profile and goals.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _calculator = const EnergyCalculator();

  late TextEditingController _nameController;
  late TextEditingController _ageController;
  late TextEditingController _heightController;
  late TextEditingController _weightController;
  late TextEditingController _targetWeightController;

  Gender _gender = Gender.unspecified;
  FitnessGoal _fitnessGoal = FitnessGoal.generalFitness;
  ActivityLevel _activityLevel = ActivityLevel.moderatelyActive;
  Set<WorkoutPreference> _preferences = {WorkoutPreference.running};
  int _avatarColorIndex = 0;
  bool _initialized = false;
  bool _saving = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final existing = FitAiScope.read(context).profile;
    _nameController = TextEditingController(text: existing?.name ?? '');
    _ageController = TextEditingController(
      text: existing != null ? existing.age.toString() : '',
    );
    _heightController = TextEditingController(
      text: existing != null ? existing.heightCm.toStringAsFixed(0) : '',
    );
    _weightController = TextEditingController(
      text: existing != null ? existing.weightKg.toStringAsFixed(1) : '',
    );
    _targetWeightController = TextEditingController(
      text: existing != null ? existing.targetWeightKg.toStringAsFixed(1) : '',
    );

    if (existing != null) {
      _gender = existing.gender;
      _fitnessGoal = existing.fitnessGoal;
      _activityLevel = existing.activityLevel;
      _preferences = existing.workoutPreferences.toSet();
      _avatarColorIndex = existing.avatarColorIndex;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _ageController.dispose();
    _heightController.dispose();
    _weightController.dispose();
    _targetWeightController.dispose();
    super.dispose();
  }

  double? _parseDouble(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.'));

  EnergyCalculationResult? _tryPreviewCalculation() {
    final age = int.tryParse(_ageController.text.trim());
    final height = _parseDouble(_heightController.text);
    final weight = _parseDouble(_weightController.text);
    final targetWeight = _parseDouble(_targetWeightController.text) ?? weight;

    if (age == null ||
        age < 10 ||
        age > 110 ||
        height == null ||
        height < 80 ||
        height > 250 ||
        weight == null ||
        weight < 25 ||
        weight > 300) {
      return null;
    }

    final previewProfile = UserProfile(
      name: _nameController.text.trim().isEmpty
          ? 'Preview'
          : _nameController.text.trim(),
      age: age,
      heightCm: height,
      weightKg: weight,
      gender: _gender,
      fitnessGoal: _fitnessGoal,
      activityLevel: _activityLevel,
      targetWeightKg: targetWeight ?? weight,
      workoutPreferences: _preferences.toList(),
      avatarColorIndex: _avatarColorIndex,
      updatedAt: DateTime.now(),
    );
    return _calculator.calculate(previewProfile);
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);

    final provider = FitAiScope.read(context);
    final profile = UserProfile(
      name: _nameController.text.trim(),
      age: int.parse(_ageController.text.trim()),
      heightCm: _parseDouble(_heightController.text)!,
      weightKg: _parseDouble(_weightController.text)!,
      gender: _gender,
      fitnessGoal: _fitnessGoal,
      activityLevel: _activityLevel,
      targetWeightKg: _parseDouble(_targetWeightController.text)!,
      workoutPreferences: _preferences.toList(),
      avatarColorIndex: _avatarColorIndex,
      updatedAt: provider.now,
    );

    await provider.saveProfile(profile);
    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Profil berhasil disimpan.')));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final hasExisting = FitAiScope.read(context).hasProfile;
    final preview = _tryPreviewCalculation();
    final previewInitials = _nameController.text.trim().isEmpty
        ? '?'
        : UserProfile(
            name: _nameController.text.trim(),
            age: 25,
            heightCm: 170,
            weightKg: 65,
            fitnessGoal: _fitnessGoal,
            activityLevel: _activityLevel,
            targetWeightKg: 65,
            workoutPreferences: const [],
            updatedAt: DateTime.now(),
          ).initials;

    return Scaffold(
      appBar: AppBar(title: Text(hasExisting ? 'Edit Profil' : 'Buat Profil')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Column(
                    children: [
                      CircleAvatar(
                        radius: 36,
                        backgroundColor: AvatarPalette.colorAt(
                          _avatarColorIndex,
                        ),
                        child: Text(
                          previewInitials,
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        children: List.generate(
                          AvatarPalette.colors.length,
                          (index) => InkWell(
                            onTap: () =>
                                setState(() => _avatarColorIndex = index),
                            customBorder: const CircleBorder(),
                            child: Container(
                              width: 28,
                              height: 28,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AvatarPalette.colors[index],
                                border: Border.all(
                                  color: _avatarColorIndex == index
                                      ? FitAiColors.primary
                                      : Colors.transparent,
                                  width: 2.5,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),
                TextFormField(
                  key: const Key('profile_name_field'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.words,
                  onChanged: (_) => setState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Nama Lengkap',
                    hintText: 'Contoh: Raka Pratama',
                    prefixIcon: Icon(Icons.person_outline_rounded),
                  ),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return 'Nama wajib diisi';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('profile_age_field'),
                        controller: _ageController,
                        keyboardType: TextInputType.number,
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Usia (tahun)',
                        ),
                        validator: (value) {
                          final parsed = int.tryParse(value?.trim() ?? '');
                          if (parsed == null || parsed < 10 || parsed > 110) {
                            return '10–110 thn';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        key: const Key('profile_height_field'),
                        controller: _heightController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Tinggi Badan (cm)',
                        ),
                        validator: (value) {
                          final parsed = _parseDouble(value ?? '');
                          if (parsed == null || parsed < 80 || parsed > 250) {
                            return '80–250 cm';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('profile_weight_field'),
                        controller: _weightController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Berat Saat Ini (kg)',
                        ),
                        validator: (value) {
                          final parsed = _parseDouble(value ?? '');
                          if (parsed == null || parsed < 25 || parsed > 300) {
                            return '25–300 kg';
                          }
                          return null;
                        },
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        key: const Key('profile_target_weight_field'),
                        controller: _targetWeightController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        onChanged: (_) => setState(() {}),
                        decoration: const InputDecoration(
                          labelText: 'Target Berat (kg)',
                        ),
                        validator: (value) {
                          final parsed = _parseDouble(value ?? '');
                          if (parsed == null || parsed < 25 || parsed > 300) {
                            return '25–300 kg';
                          }
                          return null;
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Text(
                  'Jenis Kelamin (Opsional)',
                  style: theme.textTheme.titleSmall,
                ),
                const SizedBox(height: 6),
                SegmentedButton<Gender>(
                  segments: Gender.values
                      .map(
                        (g) => ButtonSegment<Gender>(
                          value: g,
                          label: Text(g.label),
                        ),
                      )
                      .toList(),
                  selected: {_gender},
                  onSelectionChanged: (selection) {
                    setState(() => _gender = selection.first);
                  },
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<FitnessGoal>(
                  key: const Key('profile_goal_dropdown'),
                  initialValue: _fitnessGoal,
                  dropdownColor: FitAiColors.surfaceElevated,
                  decoration: const InputDecoration(
                    labelText: 'Target Kebugaran',
                    prefixIcon: Icon(Icons.flag_outlined),
                  ),
                  items: FitnessGoal.values
                      .map(
                        (goal) => DropdownMenuItem(
                          value: goal,
                          child: Text(goal.label),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _fitnessGoal = value);
                    }
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  _fitnessGoal.description,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<ActivityLevel>(
                  key: const Key('profile_activity_dropdown'),
                  initialValue: _activityLevel,
                  dropdownColor: FitAiColors.surfaceElevated,
                  decoration: const InputDecoration(
                    labelText: 'Tingkat Aktivitas',
                    prefixIcon: Icon(Icons.directions_run_outlined),
                  ),
                  items: ActivityLevel.values
                      .map(
                        (level) => DropdownMenuItem(
                          value: level,
                          child: Text('${level.label} (×${level.multiplier})'),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    if (value != null) {
                      setState(() => _activityLevel = value);
                    }
                  },
                ),
                const SizedBox(height: 6),
                Text(
                  _activityLevel.description,
                  style: theme.textTheme.bodySmall,
                ),
                const SizedBox(height: 16),
                Text('Preferensi Latihan', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: WorkoutPreference.values.map((pref) {
                    final selected = _preferences.contains(pref);
                    return FilterChip(
                      label: Text(pref.label),
                      selected: selected,
                      onSelected: (isSelected) {
                        setState(() {
                          if (isSelected) {
                            _preferences.add(pref);
                          } else {
                            _preferences.remove(pref);
                          }
                        });
                      },
                    );
                  }).toList(),
                ),
                if (preview != null) ...[
                  const SizedBox(height: 18),
                  FitnessCard(
                    elevated: true,
                    borderColor: FitAiColors.primary.withValues(alpha: 0.35),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Pratinjau Estimasi Energi',
                              style: theme.textTheme.titleSmall,
                            ),
                            TextButton(
                              onPressed: () =>
                                  showEnergyCalculationSheet(context, preview),
                              child: const Text('Lihat Rumus'),
                            ),
                          ],
                        ),
                        Text(
                          'BMR (istirahat): ${preview.bmrKcal} kkal/hari • '
                          'TDEE (harian): ${preview.tdeeKcal} kkal/hari • '
                          'Target Asupan: ${preview.targetCaloriesKcal} kkal/hari',
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: FitAiColors.primary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Menggunakan ${preview.methodName}. Estimasi ini bukan pengukuran medis.',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 22),
                PrimaryButton(
                  key: const Key('save_profile_button'),
                  label: _saving
                      ? 'Menyimpan...'
                      : (hasExisting ? 'Simpan Perubahan' : 'Simpan Profil'),
                  icon: Icons.save_outlined,
                  isLoading: _saving,
                  onPressed: _save,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
