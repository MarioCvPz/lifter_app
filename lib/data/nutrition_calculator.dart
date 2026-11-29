import 'dart:math' as math;

import '../models/models.dart';

/// Calorías y macros diarios a partir del perfil: basal → mantenimiento →
/// calorías objetivo → macros.
class NutritionCalculator {
  NutritionCalculator._();

  /// Para perfiles antiguos sin fecha de nacimiento.
  static const defaultAge = 30;

  // Coeficientes de la fórmula de Mifflin-St Jeor.
  static const bmrPerKg = 10.0;
  static const bmrPerCm = 6.25;
  static const bmrPerYear = 5.0;
  static const bmrMaleConstant = 5.0;
  static const bmrFemaleConstant = -161.0;

  static const femaleSex = 'Mujer';

  /// La ISSN recomienda de 1,4 a 2,0 g/kg a quien entrena.
  static const proteinPerKg = 1.8;

  static const referenceBmi = 25.0;

  static const fatCaloriesShare = 0.25;

  static const kcalPerGramFat = 9;
  static const kcalPerGramProteinOrCarbs = 4;

  /// Mifflin-St Jeor: 10 × kg + 6,25 × cm − 5 × edad, + 5 (hombre) o − 161
  /// (mujer).
  static double bmr(UserProfile profile) {
    final age = profile.age ?? defaultAge;
    final sexConstant = profile.sex == femaleSex
        ? bmrFemaleConstant
        : bmrMaleConstant;
    return bmrPerKg * profile.weightKg +
        bmrPerCm * profile.heightCm -
        bmrPerYear * age +
        sexConstant;
  }

  /// Basal × [ActivityLevel.activityFactor].
  static double maintenance(UserProfile profile) {
    return bmr(profile) * profile.activityLevel.activityFactor;
  }

  /// Mantenimiento + [TrainingGoal.calorieAdjustment]. Nunca baja del basal.
  static double targetCalories(UserProfile profile) {
    final target = maintenance(profile) + profile.goal.calorieAdjustment;
    return math.max(target, bmr(profile));
  }

  /// El menor entre el peso real y el de un IMC de 25, para que con mucho
  /// sobrepeso no salga una proteína exagerada.
  static double referenceWeightKg(UserProfile profile) {
    final heightM = profile.heightCm / 100;
    return math.min(profile.weightKg, referenceBmi * heightM * heightM);
  }

  /// Proteína por kg de referencia, grasa el 25 % de las calorías e hidratos
  /// el resto. Se redondea solo al final para no acumular errores.
  static DailyMacros macros(UserProfile profile) {
    final kcal = targetCalories(profile);
    final protein = referenceWeightKg(profile) * proteinPerKg;
    final fat = kcal * fatCaloriesShare / kcalPerGramFat;
    final carbsKcal =
        kcal - protein * kcalPerGramProteinOrCarbs - fat * kcalPerGramFat;
    final carbs = math.max(0.0, carbsKcal / kcalPerGramProteinOrCarbs);

    return DailyMacros(
      kcal: kcal.roundToDouble(),
      protein: protein.roundToDouble(),
      carbs: carbs.roundToDouble(),
      fat: fat.roundToDouble(),
    );
  }
}
