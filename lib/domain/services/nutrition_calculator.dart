import 'dart:math';

import '../entities/enums.dart';
import '../entities/nutrition.dart';
import '../entities/user_profile.dart';

/// Evidence-based estimates (Mifflin-St Jeor). Shown to the user as estimates, not medical advice.
class NutritionCalculator {
  static MacroTargets targets(UserProfile p, {int? trainingDays}) {
    final bmr = 10 * p.weightKg + 6.25 * p.heightCm - 5 * p.age + (p.sex == Sex.male ? 5 : -161);
    final days = trainingDays ?? p.daysPerWeek;
    final activity = min(1.2 + 0.05 * days, 1.55);
    final tdee = bmr * activity + sportKcalPerDay(p);
    var kcal = switch (p.goal) {
      Goal.fatLoss => tdee * 0.8,
      Goal.muscle => tdee * 1.1,
      Goal.strength => tdee * 1.05,
      Goal.fitness => tdee,
      Goal.recomp => tdee * 0.9, // small deficit: lose fat slowly while building muscle
    };
    kcal += p.kcalAdjust; // learned from the body-weight trend
    kcal = max(kcal, bmr * 1.05); // never prescribe below BMR
    // Underweight (BMI < 18.5): never a calorie deficit, whatever the goal.
    if (isUnderweight(p)) kcal = max(kcal, tdee);
    final proteinPerKg = switch (p.goal) {
      Goal.fatLoss => 2.0,
      Goal.muscle || Goal.strength => 1.8,
      Goal.fitness => 1.6,
      Goal.recomp => 2.2,
    };
    final protein = p.weightKg * proteinPerKg;
    final fat = kcal * 0.25 / 9;
    final carbs = max(0.0, (kcal - protein * 4 - fat * 9) / 4);
    return MacroTargets(kcal: kcal.round(), protein: protein.round(), carbs: carbs.round(), fat: fat.round());
  }

  static double bmi(UserProfile p) => p.weightKg / pow(p.heightCm / 100, 2);
  static bool isUnderweight(UserProfile p) => bmi(p) < 18.5;

  /// Extra energy from the user's sports, averaged over the week. Each session is assumed
  /// to last an hour: (MET − 1) × kg × 1 h. A football match (MET 7) at 80 kg ≈ 480 kcal.
  static double sportKcalPerDay(UserProfile p) =>
      p.sports.fold<double>(0, (a, s) => a + (s.met - 1).clamp(0, 12) * p.weightKg) / 7;

  /// Daily water target in ml (35 ml/kg + 500 ml on training days), rounded to 250 ml.
  static int waterTargetMl(UserProfile p, {required bool trainingDay}) {
    final ml = p.weightKg * 35 + (trainingDay ? 500 : 0);
    return ((ml / 250).round() * 250).clamp(1500, 5000);
  }
}
