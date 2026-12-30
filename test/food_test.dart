import 'package:flutter_test/flutter_test.dart';
import 'package:raffa/data/content/food_data.dart';

void main() {
  test('food values scale with grams', () {
    final rice = kFoods.firstWhere((f) => f.id == 'rice_white');
    final v = rice.forGrams(200);
    expect(v.kcal, 260);
    expect(v.carbs, closeTo(56, .01));
  });

  test('every food has consistent energy (macros ≈ kcal within 20%)', () {
    for (final f in kFoods) {
      final fromMacros = f.protein * 4 + f.carbs * 4 + f.fat * 9;
      expect((fromMacros - f.kcal).abs() / f.kcal, lessThan(.2), reason: f.name);
    }
  });

  test('arabic search ignores hamza and taa marbuta', () {
    expect(searchFoods('ارز').map((f) => f.id), contains('rice_white'));
    expect(searchFoods('جبنه').map((f) => f.id), contains('feta'));
    expect(searchFoods('').length, kFoods.length);
  });
}
