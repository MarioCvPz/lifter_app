part of 'models.dart';

// Comidas registradas y objetivo diario de calorías y macros
// (`users/{uid}/nutrition`).

class NutritionEntry {
  const NutritionEntry({
    required this.id,
    required this.food,
    required this.grams,
    required this.date,
  });

  final String id;
  final Food food;
  final double grams;
  final DateTime date;

  factory NutritionEntry.fromMap(String id, Map<String, dynamic> m) =>
      NutritionEntry(
        id: id,
        food: Food.fromMap(Map<String, dynamic>.from(m['food'])),
        grams: (m['grams'] as num).toDouble(),
        date: (m['date'] as Timestamp).toDate(),
      );

  Map<String, dynamic> toMap() => {
    'food': food.toMap(),
    'grams': grams,
    'date': Timestamp.fromDate(date),
  };

  double get kcal => food.kcalPer100 * grams / 100;
  double get protein => food.proteinPer100 * grams / 100;
  double get carbs => food.carbsPer100 * grams / 100;
  double get fat => food.fatPer100 * grams / 100;
}

class DailyMacros {
  const DailyMacros({
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
}

// --- Plan de entrenamiento ---
