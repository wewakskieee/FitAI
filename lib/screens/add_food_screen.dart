import 'package:material_ui/material_ui.dart';

import '../models/food_entry.dart';
import '../providers/fitai_provider.dart';
import '../services/date_formatter.dart';
import '../theme/fitai_theme.dart';
import '../widgets/design_system/fitai_components.dart';

class _FoodPreset {
  const _FoodPreset({
    required this.name,
    required this.servingSize,
    required this.calories,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final String name;
  final String servingSize;
  final int calories;
  final double protein;
  final double carbs;
  final double fat;
}

/// Functional manual food logging & editing screen updating SQLite and Daily Nutrition.
class AddFoodScreen extends StatefulWidget {
  const AddFoodScreen({super.key, this.existingEntry});

  final FoodEntry? existingEntry;

  @override
  State<AddFoodScreen> createState() => _AddFoodScreenState();
}

class _AddFoodScreenState extends State<AddFoodScreen> {
  static const _presets = <_FoodPreset>[
    _FoodPreset(
      name: 'Dada Ayam Panggang & Nasi Merah',
      servingSize: '1 porsi (300 g)',
      calories: 480,
      protein: 42,
      carbs: 52,
      fat: 9,
    ),
    _FoodPreset(
      name: 'Oatmeal Pisang & Telur Rebus',
      servingSize: '1 mangkuk',
      calories: 360,
      protein: 18,
      carbs: 48,
      fat: 10,
    ),
    _FoodPreset(
      name: 'Tempe Tahu & Sayur Tumis',
      servingSize: '1 porsi (220 g)',
      calories: 310,
      protein: 21,
      carbs: 28,
      fat: 12,
    ),
  ];

  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _servingSizeController = TextEditingController(text: '1 porsi');
  final _caloriesController = TextEditingController();
  final _proteinController = TextEditingController();
  final _carbsController = TextEditingController();
  final _fatController = TextEditingController();

  MealType _mealType = MealType.lunch;
  late DateTime _consumedAt;
  bool _initialized = false;
  bool _saving = false;

  bool get _isEditing => widget.existingEntry != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_initialized) return;
    _initialized = true;

    final existing = widget.existingEntry;
    if (existing != null) {
      _nameController.text = existing.foodName;
      _servingSizeController.text = existing.servingSize;
      _caloriesController.text = existing.calories.toString();
      _proteinController.text = existing.protein.toStringAsFixed(
        existing.protein % 1 == 0 ? 0 : 1,
      );
      _carbsController.text = existing.carbohydrates.toStringAsFixed(
        existing.carbohydrates % 1 == 0 ? 0 : 1,
      );
      _fatController.text = existing.fat.toStringAsFixed(
        existing.fat % 1 == 0 ? 0 : 1,
      );
      _mealType = existing.mealCategory;
      _consumedAt = existing.consumedAt;
    } else {
      _consumedAt = FitAiScope.read(context).now;
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _servingSizeController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _carbsController.dispose();
    _fatController.dispose();
    super.dispose();
  }

  void _applyPreset(_FoodPreset preset) {
    setState(() {
      _nameController.text = preset.name;
      _servingSizeController.text = preset.servingSize;
      _caloriesController.text = preset.calories.toString();
      _proteinController.text = preset.protein.toStringAsFixed(0);
      _carbsController.text = preset.carbs.toStringAsFixed(0);
      _fatController.text = preset.fat.toStringAsFixed(0);
    });
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_consumedAt),
    );
    if (picked == null) return;
    setState(() {
      _consumedAt = DateTime(
        _consumedAt.year,
        _consumedAt.month,
        _consumedAt.day,
        picked.hour,
        picked.minute,
      );
    });
  }

  double _parseNonNegativeDouble(String text) =>
      double.tryParse(text.trim().replaceAll(',', '.')) ?? 0;

  Future<void> _saveFood() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    setState(() => _saving = true);
    final provider = FitAiScope.read(context);

    final calories = int.parse(_caloriesController.text.trim());
    final protein = _parseNonNegativeDouble(_proteinController.text);
    final carbs = _parseNonNegativeDouble(_carbsController.text);
    final fat = _parseNonNegativeDouble(_fatController.text);
    final serving = _servingSizeController.text.trim().isEmpty
        ? '1 porsi'
        : _servingSizeController.text.trim();

    if (_isEditing) {
      final updated = widget.existingEntry!.copyWith(
        foodName: _nameController.text.trim(),
        servingSize: serving,
        mealCategory: _mealType,
        calories: calories,
        protein: protein,
        carbohydrates: carbs,
        fat: fat,
        consumedAt: _consumedAt,
      );
      await provider.updateFoodEntry(updated);
    } else {
      await provider.addFoodEntry(
        name: _nameController.text,
        servingSize: serving,
        mealType: _mealType,
        calories: calories,
        proteinGrams: protein,
        carbsGrams: carbs,
        fatGrams: fat,
        loggedAt: _consumedAt,
      );
    }

    if (!mounted) return;
    setState(() => _saving = false);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            _isEditing
                ? 'Catatan makanan berhasil diperbarui.'
                : 'Makanan ditambahkan ke ringkasan nutrisi.',
          ),
        ),
      );
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? 'Edit Makanan' : 'Tambah Makanan'),
      ),
      body: SafeArea(
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Kategori Waktu Makan', style: theme.textTheme.titleSmall),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: MealType.values.map((meal) {
                    return ChoiceChip(
                      label: Text(meal.label),
                      selected: _mealType == meal,
                      onSelected: (_) => setState(() => _mealType = meal),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  key: const Key('food_name_field'),
                  controller: _nameController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: const InputDecoration(
                    labelText: 'Nama Makanan / Minuman',
                    hintText: 'Contoh: Nasi Ayam Bakar',
                    prefixIcon: Icon(Icons.restaurant_menu_rounded),
                  ),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextFormField(
                        key: const Key('food_serving_size_field'),
                        controller: _servingSizeController,
                        decoration: const InputDecoration(
                          labelText: 'Ukuran Porsi',
                          hintText: 'Contoh: 1 porsi / 150 g',
                          prefixIcon: Icon(Icons.scale_outlined),
                        ),
                        validator: (v) => (v == null || v.trim().isEmpty)
                            ? 'Wajib diisi'
                            : null,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      flex: 2,
                      child: FitnessCard(
                        elevated: true,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 11,
                        ),
                        onTap: _pickTime,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Waktu',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: FitAiColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Row(
                              children: [
                                const Icon(
                                  Icons.schedule_rounded,
                                  size: 16,
                                  color: FitAiColors.primary,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  DateFormatter.formatTime(_consumedAt),
                                  style: theme.textTheme.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                TextFormField(
                  key: const Key('food_calories_field'),
                  controller: _caloriesController,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(
                    labelText: 'Kalori (kkal)',
                    prefixIcon: Icon(Icons.bolt_rounded),
                  ),
                  validator: (value) {
                    final parsed = int.tryParse(value?.trim() ?? '');
                    if (parsed == null || parsed <= 0 || parsed > 10000) {
                      return 'Masukkan kalori > 0';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        key: const Key('food_protein_field'),
                        controller: _proteinController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Protein (g)',
                        ),
                        validator: _validateMacro,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        key: const Key('food_carbs_field'),
                        controller: _carbsController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Karbo (g)',
                        ),
                        validator: _validateMacro,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextFormField(
                        key: const Key('food_fat_field'),
                        controller: _fatController,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: const InputDecoration(
                          labelText: 'Lemak (g)',
                        ),
                        validator: _validateMacro,
                      ),
                    ),
                  ],
                ),
                if (!_isEditing) ...[
                  const SizedBox(height: 18),
                  Text(
                    'Template Input Manual (opsional, dapat diedit)',
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _presets.map((preset) {
                      return ActionChip(
                        avatar: const Icon(Icons.edit_note, size: 18),
                        label: Text('${preset.name} (${preset.calories} kkal)'),
                        onPressed: () => _applyPreset(preset),
                      );
                    }).toList(),
                  ),
                ],
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          decoration: const BoxDecoration(
            color: FitAiColors.surface,
            border: Border(top: BorderSide(color: FitAiColors.border)),
          ),
          child: PrimaryButton(
            key: const Key('save_food_button'),
            label: _saving
                ? 'Menyimpan...'
                : (_isEditing ? 'Simpan Perubahan' : 'Simpan Makanan'),
            icon: Icons.save_outlined,
            isLoading: _saving,
            onPressed: _saveFood,
          ),
        ),
      ),
    );
  }

  String? _validateMacro(String? value) {
    if (value == null || value.trim().isEmpty) return 'Wajib';
    final parsed = double.tryParse(value.trim().replaceAll(',', '.'));
    if (parsed == null || parsed < 0 || parsed > 2000) {
      return 'Tidak valid';
    }
    return null;
  }
}
