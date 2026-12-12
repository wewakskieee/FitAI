import 'user_profile.dart';

/// Meal category for logged food entries.
enum MealType {
  breakfast(label: 'Sarapan'),
  lunch(label: 'Makan Siang'),
  dinner(label: 'Makan Malam'),
  snack(label: 'Camilan');

  const MealType({required this.label});

  final String label;

  static MealType fromStorage(String? value) {
    return MealType.values.firstWhere(
      (meal) => meal.name == value,
      orElse: () => MealType.lunch,
    );
  }
}

/// Single food intake entry stored in SQLite (`food_entries`).
class FoodEntry {
  const FoodEntry({
    required this.id,
    this.userId = UserProfile.defaultUserId,
    String? foodName,
    String? name,
    this.servingSize = '1 porsi',
    MealType? mealCategory,
    MealType? mealType,
    required this.calories,
    double? protein,
    double? proteinGrams,
    double? carbohydrates,
    double? carbsGrams,
    double? fat,
    double? fatGrams,
    DateTime? consumedAt,
    DateTime? loggedAt,
  }) : foodName = foodName ?? name ?? '',
       mealCategory = mealCategory ?? mealType ?? MealType.lunch,
       protein = protein ?? proteinGrams ?? 0,
       carbohydrates = carbohydrates ?? carbsGrams ?? 0,
       fat = fat ?? fatGrams ?? 0,
       _consumedAt = consumedAt ?? loggedAt;

  final String id;
  final String userId;
  final String foodName;
  final String servingSize;
  final MealType mealCategory;
  final int calories;
  final double protein;
  final double carbohydrates;
  final double fat;
  final DateTime? _consumedAt;

  DateTime get consumedAt => _consumedAt ?? DateTime.now();

  // Backward-compatible getters used by UI widgets.
  String get name => foodName;
  MealType get mealType => mealCategory;
  double get proteinGrams => protein;
  double get carbsGrams => carbohydrates;
  double get fatGrams => fat;
  DateTime get loggedAt => consumedAt;

  FoodEntry copyWith({
    String? id,
    String? userId,
    String? foodName,
    String? servingSize,
    MealType? mealCategory,
    int? calories,
    double? protein,
    double? carbohydrates,
    double? fat,
    DateTime? consumedAt,
  }) {
    return FoodEntry(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      foodName: foodName ?? this.foodName,
      servingSize: servingSize ?? this.servingSize,
      mealCategory: mealCategory ?? this.mealCategory,
      calories: calories ?? this.calories,
      protein: protein ?? this.protein,
      carbohydrates: carbohydrates ?? this.carbohydrates,
      fat: fat ?? this.fat,
      consumedAt: consumedAt ?? this.consumedAt,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'foodName': foodName,
      'servingSize': servingSize,
      'mealCategory': mealCategory.name,
      'calories': calories,
      'protein': protein,
      'carbohydrates': carbohydrates,
      'fat': fat,
      'consumedAt': consumedAt.toIso8601String(),
    };
  }

  factory FoodEntry.fromJson(Map<String, dynamic> json) {
    return FoodEntry(
      id: json['id'] as String? ?? '',
      userId: json['userId'] as String? ?? UserProfile.defaultUserId,
      foodName: (json['foodName'] ?? json['name']) as String? ?? '',
      servingSize: json['servingSize'] as String? ?? '1 porsi',
      mealCategory: MealType.fromStorage(
        (json['mealCategory'] ?? json['mealType']) as String?,
      ),
      calories: (json['calories'] as num?)?.toInt() ?? 0,
      protein:
          ((json['protein'] ?? json['proteinGrams']) as num?)?.toDouble() ?? 0,
      carbohydrates:
          ((json['carbohydrates'] ?? json['carbsGrams']) as num?)?.toDouble() ??
          0,
      fat: ((json['fat'] ?? json['fatGrams']) as num?)?.toDouble() ?? 0,
      consumedAt:
          DateTime.tryParse(
            (json['consumedAt'] ?? json['loggedAt']) as String? ?? '',
          ) ??
          DateTime.now(),
    );
  }

  Map<String, Object?> toDbMap() {
    return {
      'id': id,
      'user_id': userId,
      'food_name': foodName,
      'serving_size': servingSize,
      'calories': calories,
      'protein': protein,
      'carbohydrates': carbohydrates,
      'fat': fat,
      'meal_category': mealCategory.name,
      'consumed_at': consumedAt.toIso8601String(),
    };
  }

  factory FoodEntry.fromDbMap(Map<String, Object?> map) {
    return FoodEntry(
      id: map['id'] as String? ?? '',
      userId: map['user_id'] as String? ?? UserProfile.defaultUserId,
      foodName: map['food_name'] as String? ?? '',
      servingSize: map['serving_size'] as String? ?? '1 porsi',
      mealCategory: MealType.fromStorage(map['meal_category'] as String?),
      calories: (map['calories'] as num?)?.toInt() ?? 0,
      protein: (map['protein'] as num?)?.toDouble() ?? 0,
      carbohydrates: (map['carbohydrates'] as num?)?.toDouble() ?? 0,
      fat: (map['fat'] as num?)?.toDouble() ?? 0,
      consumedAt:
          DateTime.tryParse(map['consumed_at'] as String? ?? '') ??
          DateTime.now(),
    );
  }
}

/// Aggregated daily nutrition intake computed from logged food entries.
class DailyNutritionSummary {
  const DailyNutritionSummary({
    required this.totalCaloriesIn,
    required this.totalProteinGrams,
    required this.totalCarbsGrams,
    required this.totalFatGrams,
    required this.entryCount,
  });

  static const empty = DailyNutritionSummary(
    totalCaloriesIn: 0,
    totalProteinGrams: 0,
    totalCarbsGrams: 0,
    totalFatGrams: 0,
    entryCount: 0,
  );

  final int totalCaloriesIn;
  final double totalProteinGrams;
  final double totalCarbsGrams;
  final double totalFatGrams;
  final int entryCount;
}
