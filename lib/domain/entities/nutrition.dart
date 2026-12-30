import 'enums.dart';

class MacroTargets {
  final int kcal;
  final int protein;
  final int carbs;
  final int fat;
  const MacroTargets({required this.kcal, required this.protein, required this.carbs, required this.fat});
}

class MealEntry {
  final String id;
  final String name;
  final MealSlot slot;
  final DateTime time;
  final int kcal;
  final double protein;
  final double carbs;
  final double fat;
  const MealEntry({
    required this.id,
    required this.name,
    required this.slot,
    required this.time,
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'slot': slot.name,
    'time': time.toIso8601String(),
    'kcal': kcal,
    'p': protein,
    'c': carbs,
    'f': fat,
  };
  factory MealEntry.fromJson(Map<String, dynamic> j) => MealEntry(
    id: j['id'] as String,
    name: j['name'] as String,
    slot: enumByName(MealSlot.values, j['slot'], MealSlot.snack),
    time: DateTime.parse(j['time'] as String),
    kcal: j['kcal'] as int,
    protein: (j['p'] as num).toDouble(),
    carbs: (j['c'] as num).toDouble(),
    fat: (j['f'] as num).toDouble(),
  );
}

class CoachDecision {
  final DecisionKind kind;
  final String message;
  final String? exerciseId;
  final bool proOnly;
  const CoachDecision(this.kind, this.message, {this.exerciseId, this.proOnly = false});
}

enum DecisionKind { increase, decrease, keep, addReps, swap, reduceVolume, deload, reduceDays, rest, info }

class Achievement {
  final String id;
  final String title;
  final String description;
  final String emoji;
  const Achievement(this.id, this.title, this.description, this.emoji);
}

/// Reference food with approximate values per 100 g (nutrition reference data, not user data).
class FoodItem {
  final String id;
  final String name;
  final double kcal;
  final double protein;
  final double carbs;
  final double fat;

  /// A familiar portion so beginners don't have to weigh food.
  final double servingGrams;
  final String servingLabel;

  /// Meals it usually belongs to: b breakfast, l lunch, d dinner, s snack.
  final String slots;
  const FoodItem(this.id, this.name, this.kcal, this.protein, this.carbs, this.fat, this.servingGrams, this.servingLabel, {this.slots = 'blds'});

  bool fitsSlot(String code) => slots.contains(code);

  ({int kcal, double protein, double carbs, double fat}) forGrams(double g) {
    final f = g / 100;
    return (kcal: (kcal * f).round(), protein: protein * f, carbs: carbs * f, fat: fat * f);
  }
}
