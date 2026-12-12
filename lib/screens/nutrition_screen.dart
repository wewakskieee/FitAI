import 'package:material_ui/material_ui.dart';

import '../models/food_entry.dart';
import '../providers/fitai_provider.dart';
import '../services/date_formatter.dart';
import '../theme/fitai_theme.dart';
import '../widgets/design_system/fitai_components.dart';
import 'add_food_screen.dart';
import 'profile_screen.dart';

/// Nutrition tab showing daily calorie & macro progress, meal filters, and full food CRUD.
class NutritionScreen extends StatefulWidget {
  const NutritionScreen({super.key});

  @override
  State<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends State<NutritionScreen> {
  MealType? _selectedMealFilter;

  void _openAddFood(BuildContext context, {FoodEntry? existingEntry}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => AddFoodScreen(existingEntry: existingEntry),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final provider = FitAiScope.of(context);
    final nutrition = provider.todayNutritionSummary;
    final estimate = provider.energyEstimate;
    final allToday = provider.todayFoodEntries;
    final filteredEntries = _selectedMealFilter == null
        ? allToday
        : allToday
              .where((e) => e.mealCategory == _selectedMealFilter)
              .toList(growable: false);
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nutrisi Harian'),
        actions: [
          IconButton(
            tooltip: 'Tambah Makanan',
            icon: const Icon(Icons.add_circle_outline_rounded),
            onPressed: () => _openAddFood(context),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
          children: [
            FitnessCard(
              child: Row(
                children: [
                  ProgressRing(
                    progress: provider.nutritionProgress,
                    size: 86,
                    color: FitAiColors.primary,
                    centerSubLabel: 'Kalori',
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        MetricDisplay(
                          label: 'Kalori Masuk Hari Ini',
                          value: '${nutrition.totalCaloriesIn}',
                          unit: 'kkal',
                          accentColor: FitAiColors.primary,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          estimate != null
                              ? 'Target estimasi: ${estimate.targetCaloriesKcal} kkal'
                              : 'Buat profil untuk menghitung target kalori harian',
                          style: theme.textTheme.bodySmall,
                        ),
                        if (estimate == null) ...[
                          const SizedBox(height: 8),
                          SecondaryButton(
                            label: 'Atur Profil',
                            icon: Icons.person_add_outlined,
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => const ProfileScreen(),
                                ),
                              );
                            },
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            FitnessCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(title: 'Makronutrien Hari Ini'),
                  const SizedBox(height: 12),
                  ProgressBar(
                    title: 'Protein',
                    progress:
                        estimate != null && estimate.proteinTargetGrams > 0
                        ? nutrition.totalProteinGrams /
                              estimate.proteinTargetGrams
                        : 0.0,
                    detail: estimate != null
                        ? '${nutrition.totalProteinGrams.toStringAsFixed(1)} g / ${estimate.proteinTargetGrams} g'
                        : '${nutrition.totalProteinGrams.toStringAsFixed(1)} g tercatat',
                    color: FitAiColors.info,
                  ),
                  const SizedBox(height: 12),
                  ProgressBar(
                    title: 'Karbohidrat',
                    progress: estimate != null && estimate.carbsTargetGrams > 0
                        ? nutrition.totalCarbsGrams / estimate.carbsTargetGrams
                        : 0.0,
                    detail: estimate != null
                        ? '${nutrition.totalCarbsGrams.toStringAsFixed(1)} g / ${estimate.carbsTargetGrams} g'
                        : '${nutrition.totalCarbsGrams.toStringAsFixed(1)} g tercatat',
                    color: const Color(0xFFFB923C),
                  ),
                  const SizedBox(height: 12),
                  ProgressBar(
                    title: 'Lemak',
                    progress: estimate != null && estimate.fatTargetGrams > 0
                        ? nutrition.totalFatGrams / estimate.fatTargetGrams
                        : 0.0,
                    detail: estimate != null
                        ? '${nutrition.totalFatGrams.toStringAsFixed(1)} g / ${estimate.fatTargetGrams} g'
                        : '${nutrition.totalFatGrams.toStringAsFixed(1)} g tercatat',
                    color: FitAiColors.primary,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              key: const Key('nutrition_add_food_button'),
              label: 'Tambah Makanan',
              icon: Icons.restaurant_rounded,
              onPressed: () => _openAddFood(context),
            ),
            const SizedBox(height: 18),
            SectionHeader(
              title: 'Catatan Makanan Hari Ini',
              subtitle:
                  '${allToday.length} entri • Tanggal lokal ${DateFormatter.formatFullDate(provider.now)}',
            ),
            const SizedBox(height: 10),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text('Semua (${allToday.length})'),
                      selected: _selectedMealFilter == null,
                      onSelected: (_) =>
                          setState(() => _selectedMealFilter = null),
                    ),
                  ),
                  ...MealType.values.map((meal) {
                    final mealTotal = allToday
                        .where((e) => e.mealCategory == meal)
                        .fold(0, (sum, e) => sum + e.calories);
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        label: Text(
                          mealTotal > 0
                              ? '${meal.label} ($mealTotal kkal)'
                              : meal.label,
                        ),
                        selected: _selectedMealFilter == meal,
                        onSelected: (_) =>
                            setState(() => _selectedMealFilter = meal),
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 10),
            if (filteredEntries.isEmpty)
              EmptyState(
                icon: Icons.restaurant_menu_rounded,
                title: _selectedMealFilter == null
                    ? 'Belum ada makanan dicatat hari ini'
                    : 'Belum ada catatan ${_selectedMealFilter!.label}',
                message: 'Catat makanan secara manual untuk memantau kalori dan makronutrien harian Anda.',
                actionLabel: 'Tambah Makanan',
                onAction: () => _openAddFood(context),
              )
            else
              ...filteredEntries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: FitnessCard(
                    elevated: true,
                    padding: const EdgeInsets.all(12),
                    onTap: () => _openAddFood(context, existingEntry: entry),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                entry.foodName,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                '${entry.mealCategory.label} • ${entry.servingSize} • ${DateFormatter.formatTime(entry.consumedAt)}',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: FitAiColors.primary,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'P ${entry.protein.toStringAsFixed(0)}g • '
                                'K ${entry.carbohydrates.toStringAsFixed(0)}g • '
                                'L ${entry.fat.toStringAsFixed(0)}g',
                                style: theme.textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                        Text(
                          '${entry.calories} kkal',
                          style: theme.textTheme.labelLarge?.copyWith(
                            color: FitAiColors.primary,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Edit makanan',
                          icon: const Icon(
                            Icons.edit_outlined,
                            size: 18,
                            color: FitAiColors.textSecondary,
                          ),
                          onPressed: () =>
                              _openAddFood(context, existingEntry: entry),
                        ),
                        IconButton(
                          tooltip: 'Hapus makanan',
                          icon: const Icon(
                            Icons.delete_outline,
                            size: 18,
                            color: FitAiColors.textSecondary,
                          ),
                          onPressed: () => provider.deleteFoodEntry(entry.id),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            const SizedBox(height: 10),
            FitnessCard(
              padding: const EdgeInsets.all(12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(
                    Icons.info_outline_rounded,
                    size: 17,
                    color: FitAiColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Pencatatan nutrisi menggunakan input manual & penyimpanan SQLite lokal (tanpa pemindai barcode atau database pangan daring).',
                      style: theme.textTheme.bodySmall,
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
