import 'package:fitai/data/fitai_database.dart';
import 'package:fitai/data/fitai_repository.dart';
import 'package:fitai/models/food_entry.dart';
import 'package:fitai/providers/fitai_provider.dart';
import 'package:fitai/screens/nutrition_screen.dart';
import 'package:fitai/theme/fitai_theme.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test(
    'FitAiProvider sums nutrition strictly by local date without duplication',
    () async {
      final repo = FitAiRepository(database: InMemoryFitAiDatabase());
      final provider = FitAiProvider(
        repository: repo,
        nowProvider: () => DateTime(2026, 12, 12, 13, 0),
      );
      await provider.load();

      // Yesterday's entry should NOT be counted in today's summary.
      await provider.addFoodEntry(
        name: 'Kemarin Malam',
        servingSize: '1 porsi',
        mealType: MealType.dinner,
        calories: 700,
        proteinGrams: 30,
        carbsGrams: 80,
        fatGrams: 25,
        loggedAt: DateTime(2026, 12, 11, 20, 0),
      );

      // Today's entry.
      await provider.addFoodEntry(
        name: 'Sarapan Telur',
        servingSize: '2 butir',
        mealType: MealType.breakfast,
        calories: 180,
        proteinGrams: 14,
        carbsGrams: 2,
        fatGrams: 12,
        loggedAt: DateTime(2026, 12, 12, 7, 30),
      );

      expect(provider.todayFoodEntries, hasLength(1));
      expect(provider.todayNutritionSummary.totalCaloriesIn, 180);
      expect(provider.todayNutritionSummary.totalProteinGrams, 14);

      // Editing today's entry updates totals without duplicating the entry.
      final created = provider.todayFoodEntries.first;
      await provider.updateFoodEntry(
        created.copyWith(calories: 250, servingSize: '3 butir', protein: 21),
      );

      expect(provider.todayFoodEntries, hasLength(1));
      expect(provider.todayNutritionSummary.totalCaloriesIn, 250);
      expect(provider.todayNutritionSummary.totalProteinGrams, 21);
      expect(provider.todayFoodEntries.first.servingSize, '3 butir');
    },
  );

  testWidgets(
    'NutritionScreen supports add, serving size, meal filter, edit, and delete',
    (tester) async {
      final repo = FitAiRepository(database: InMemoryFitAiDatabase());
      final provider = FitAiProvider(
        repository: repo,
        nowProvider: () => DateTime(2026, 12, 12, 12, 30),
      );
      await provider.load();

      await tester.pumpWidget(
        FitAiScope(
          provider: provider,
          child: MaterialApp(
            theme: FitAiTheme.darkTheme,
            home: const NutritionScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap Add Food button.
      await tester.ensureVisible(
        find.byKey(const Key('nutrition_add_food_button')),
      );
      await tester.tap(find.byKey(const Key('nutrition_add_food_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sarapan'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const Key('food_name_field')),
        'Bubur Ayam',
      );
      await tester.enterText(
        find.byKey(const Key('food_serving_size_field')),
        '1 mangkuk (250 g)',
      );
      await tester.enterText(
        find.byKey(const Key('food_calories_field')),
        '320',
      );
      await tester.enterText(find.byKey(const Key('food_protein_field')), '16');
      await tester.enterText(find.byKey(const Key('food_carbs_field')), '42');
      await tester.enterText(find.byKey(const Key('food_fat_field')), '9');

      await tester.tap(find.byKey(const Key('save_food_button')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Bubur Ayam'),
        250,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Bubur Ayam'), findsOneWidget);
      expect(find.textContaining('1 mangkuk (250 g)'), findsOneWidget);

      // 2. Edit the food entry.
      await tester.tap(find.byIcon(Icons.edit_outlined).first);
      await tester.pumpAndSettle();

      expect(find.text('Edit Makanan'), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('food_calories_field')),
        '410',
      );
      await tester.tap(find.byKey(const Key('save_food_button')));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      expect(provider.todayNutritionSummary.totalCaloriesIn, 410);
      expect(find.text('410 kkal'), findsOneWidget);

      // 3. Delete the food entry.
      await tester.tap(find.byIcon(Icons.delete_outline).first);
      await tester.pumpAndSettle();

      expect(provider.todayFoodEntries, isEmpty);
      expect(find.text('Belum ada makanan dicatat hari ini'), findsOneWidget);
    },
  );
}
