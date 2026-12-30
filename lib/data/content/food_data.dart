import '../../domain/entities/nutrition.dart';

/// Common foods with approximate values per 100 g (cooked where stated).
/// Sources: USDA FoodData Central averages. Packaged products vary: the label wins.
const List<FoodItem> kFoods = [
  // Proteins
  FoodItem('chicken_breast', 'صدر دجاج مشوي', 165, 31, 0, 3.6, 120, 'قطعة متوسطة', slots: 'ld'),
  FoodItem('chicken_thigh', 'فخذ دجاج بدون جلد مطبوخ', 179, 24.8, 0, 8.2, 100, 'قطعة', slots: 'ld'),
  FoodItem('beef_lean', 'لحم بقري مفروم قليل الدهن مطبوخ', 217, 26, 0, 11.7, 100, 'حصة', slots: 'ld'),
  FoodItem('lamb_lean', 'لحم غنم قليل الدهن مطبوخ', 191, 28, 0, 7.7, 100, 'حصة', slots: 'ld'),
  FoodItem('white_fish', 'سمك أبيض مشوي', 105, 23, 0, 0.9, 150, 'قطعة', slots: 'ld'),
  FoodItem('salmon', 'سلمون مطبوخ', 206, 22, 0, 12, 120, 'قطعة', slots: 'ld'),
  FoodItem('tuna_water', 'تونة بالماء مصفاة', 116, 26, 0, 0.8, 80, 'علبة صغيرة', slots: 'bld'),
  FoodItem('egg', 'بيض كامل', 143, 12.6, 0.7, 9.5, 50, 'بيضة', slots: 'b'),
  FoodItem('egg_white', 'بياض بيض', 52, 10.9, 0.7, 0.2, 33, 'بياض بيضة', slots: 'b'),
  FoodItem('whey', 'بروتين واي (راجع الملصق)', 400, 80, 8, 6.7, 30, 'سكوب', slots: 's'),
  // Dairy
  FoodItem('milk_full', 'حليب كامل الدسم', 61, 3.2, 4.8, 3.3, 240, 'كوب', slots: 'bs'),
  FoodItem('milk_low', 'حليب قليل الدسم', 42, 3.4, 5, 1, 240, 'كوب', slots: 'bs'),
  FoodItem('laban', 'لبن رائب قليل الدسم', 42, 3.3, 4.8, 1, 240, 'كوب', slots: 'lds'),
  FoodItem('yogurt', 'زبادي عادي', 61, 3.5, 4.7, 3.3, 170, 'علبة', slots: 'bs'),
  FoodItem('greek_yogurt', 'زبادي يوناني قليل الدسم', 73, 10, 3.9, 1.9, 170, 'علبة', slots: 'bs'),
  FoodItem('feta', 'جبنة فيتا', 264, 14.2, 4.1, 21.3, 30, 'شريحة', slots: 'b'),
  FoodItem('cheddar', 'جبنة شيدر', 403, 25, 1.3, 33, 20, 'شريحة', slots: 'bs'),
  // Carbs
  FoodItem('rice_white', 'أرز أبيض مطبوخ', 130, 2.7, 28, 0.3, 150, 'كوب', slots: 'ld'),
  FoodItem('rice_brown', 'أرز بني مطبوخ', 112, 2.6, 23.5, 0.9, 150, 'كوب', slots: 'ld'),
  FoodItem('pasta', 'معكرونة مطبوخة', 158, 5.8, 30.9, 0.9, 140, 'كوب', slots: 'ld'),
  FoodItem('pita_white', 'خبز عربي أبيض', 275, 9.1, 55.7, 1.2, 60, 'رغيف', slots: 'bld'),
  FoodItem('pita_wheat', 'خبز عربي بر', 266, 9.8, 55, 2.6, 60, 'رغيف', slots: 'bld'),
  FoodItem('toast', 'خبز توست أبيض', 265, 9, 49, 3.2, 25, 'شريحة', slots: 'b'),
  FoodItem('oats', 'شوفان', 389, 16.9, 66.3, 6.9, 40, 'نصف كوب', slots: 'b'),
  FoodItem('potato', 'بطاطس مسلوقة', 87, 1.9, 20.1, 0.1, 150, 'حبة متوسطة', slots: 'ld'),
  FoodItem('sweet_potato', 'بطاطا حلوة مشوية', 90, 2, 20.7, 0.2, 150, 'حبة متوسطة', slots: 'ld'),
  // Legumes
  FoodItem('foul', 'فول مدمس', 110, 7.6, 19.7, 0.4, 200, 'صحن', slots: 'b'),
  FoodItem('hummus', 'حمص بالطحينة', 166, 7.9, 14.3, 9.6, 60, '3 ملاعق كبيرة', slots: 'bld'),
  FoodItem('chickpeas', 'حمص حب مطبوخ', 164, 8.9, 27.4, 2.6, 160, 'كوب', slots: 'ld'),
  FoodItem('lentils', 'عدس مطبوخ', 116, 9, 20.1, 0.4, 200, 'صحن', slots: 'ld'),
  FoodItem('falafel', 'فلافل', 333, 13.3, 31.8, 17.8, 17, 'حبة', slots: 'b'),
  // Fruit & veg
  FoodItem('dates', 'تمر', 282, 2.5, 75, 0.4, 10, 'حبة', slots: 'bs'),
  FoodItem('banana', 'موز', 89, 1.1, 22.8, 0.3, 118, 'حبة متوسطة', slots: 'bs'),
  FoodItem('apple', 'تفاح', 52, 0.3, 13.8, 0.2, 180, 'حبة', slots: 's'),
  FoodItem('orange', 'برتقال', 47, 0.9, 11.8, 0.1, 130, 'حبة', slots: 's'),
  FoodItem('salad', 'سلطة خضار بدون صوص', 17, 0.9, 3.5, 0.2, 150, 'صحن', slots: 'ld'),
  // Fats & extras
  FoodItem('olive_oil', 'زيت زيتون', 884, 0, 0, 100, 14, 'ملعقة كبيرة', slots: 'bld'),
  FoodItem('peanut_butter', 'زبدة فول سوداني', 588, 25, 20, 50, 16, 'ملعقة كبيرة', slots: 'bs'),
  FoodItem('almonds', 'لوز', 579, 21.2, 21.6, 49.9, 28, 'حفنة', slots: 's'),
  FoodItem('honey', 'عسل', 304, 0.3, 82.4, 0, 21, 'ملعقة كبيرة', slots: 'b'),
  // Common meals, snacks and drinks (healthy or not) so logging matches real life.
  FoodItem('cornflakes_milk', 'كورن فليكس بالحليب', 111.1, 3.9, 18.3, 2.8, 180, 'صحن', slots: 'b'),
  FoodItem('cornflakes_dry', 'كورن فليكس بدون حليب', 376.7, 6.7, 83.3, 1, 30, 'صحن صغير', slots: 'bs'),
  FoodItem('tuna_oil', 'تونة بالزيت مصفاة', 197.5, 28.8, 0, 8.8, 80, 'علبة صغيرة', slots: 'bld'),
  FoodItem('shakshuka', 'شكشوكة', 104, 5.6, 4.8, 6.8, 250, 'صحن', slots: 'bd'),
  FoodItem('fatayer_cheese', 'فطيرة جبن', 275, 9.2, 31.7, 12.5, 120, 'حبة', slots: 'bs'),
  FoodItem('fatayer_zaatar', 'فطيرة زعتر', 300, 6, 40, 13, 100, 'حبة', slots: 'bs'),
  FoodItem('manakish_cheese', 'مناقيش جبن', 250, 9.4, 26.7, 11.7, 180, 'حبة', slots: 'b'),
  FoodItem('labneh', 'لبنة', 160, 8, 4, 12, 50, 'ملعقتان كبيرتان', slots: 'b'),
  FoodItem('cheese_triangles', 'جبنة مثلثات', 294.1, 11.8, 5.9, 25, 34, 'قطعتان', slots: 'bs'),
  FoodItem('jam', 'مربى', 250, 0, 65, 0, 20, 'ملعقة كبيرة', slots: 'b'),
  FoodItem('croissant', 'كرواسون سادة', 408.3, 8.3, 43.3, 21.7, 60, 'حبة', slots: 'bs'),
  FoodItem('croissant_choc', 'كرواسون شوكولاتة', 412.5, 7.5, 47.5, 21.2, 80, 'حبة', slots: 'bs'),
  FoodItem('pancakes', 'بان كيك بالعسل', 220, 6, 28, 9.3, 150, 'حبتان', slots: 'b'),
  FoodItem('grilled_cheese', 'توست بالجبن مشوي', 250, 10.8, 23.3, 12.5, 120, 'ساندويتش', slots: 'bs'),
  FoodItem('fried_eggs', 'بيض مقلي', 163.6, 11.8, 0.9, 12.7, 110, 'بيضتان', slots: 'b'),
  FoodItem('omelette', 'أومليت بالخضار', 104.5, 8.2, 1.8, 7.3, 220, '3 بيضات', slots: 'b'),
  FoodItem('masoub', 'معصوب', 200, 4, 28.3, 8, 300, 'صحن', slots: 'b'),
  FoodItem('balaleet', 'بلاليط', 180, 4, 28, 6, 250, 'صحن', slots: 'b'),
  FoodItem('choc_milk', 'حليب بالشوكولاتة', 84, 3.2, 12, 2.4, 250, 'كوب', slots: 'bs'),
  FoodItem('oj_packed', 'عصير برتقال', 44.8, 0.8, 10.4, 0, 250, 'كوب', slots: 'bs'),
  FoodItem('kabsa_chicken', 'كبسة دجاج', 162.5, 8.8, 18.8, 5.5, 400, 'صحن', slots: 'ld'),
  FoodItem('mandi_meat', 'مندي لحم', 195, 10, 17.5, 9.2, 400, 'صحن', slots: 'ld'),
  FoodItem('maqluba', 'مقلوبة', 160, 6.3, 18.6, 6.6, 350, 'صحن', slots: 'ld'),
  FoodItem('biryani_chicken', 'برياني دجاج', 171.4, 8.6, 20, 6, 350, 'صحن', slots: 'ld'),
  FoodItem('shawarma_chicken', 'شاورما دجاج', 200, 11.2, 18, 8.8, 250, 'ساندويتش عربي', slots: 'lds'),
  FoodItem('shawarma_meat', 'شاورما لحم', 220, 10.4, 18, 11.6, 250, 'ساندويتش عربي', slots: 'lds'),
  FoodItem('burger_beef', 'برجر لحم', 236.4, 12.3, 18.2, 12.3, 220, 'ساندويتش', slots: 'ld'),
  FoodItem('burger_chicken', 'برجر دجاج مقلي', 243.5, 10.9, 20.9, 12.6, 230, 'ساندويتش', slots: 'ld'),
  FoodItem('fries', 'بطاطس مقلية', 312, 3.4, 41, 14.5, 117, 'حجم وسط', slots: 'lds'),
  FoodItem('pizza_margherita', 'بيتزا مارغريتا', 254.5, 10.9, 30, 9.1, 110, 'شريحة', slots: 'lds'),
  FoodItem('pizza_pepperoni', 'بيتزا ببروني', 281.8, 11.8, 30.9, 11.8, 110, 'شريحة', slots: 'lds'),
  FoodItem('pasta_bolognese', 'مكرونة باللحم والصلصة', 160, 7.3, 20, 5.3, 300, 'صحن', slots: 'ld'),
  FoodItem('pasta_alfredo', 'مكرونة بالكريمة', 216.7, 6, 21.7, 11.7, 300, 'صحن', slots: 'ld'),
  FoodItem('jareesh', 'جريش', 120, 4, 18.3, 3.3, 300, 'صحن', slots: 'ld'),
  FoodItem('saleeg', 'سليق', 148.6, 7.1, 17.1, 5.7, 350, 'صحن', slots: 'ld'),
  FoodItem('marqooq', 'مرقوق', 120, 6.2, 13.8, 4.2, 400, 'صحن', slots: 'ld'),
  FoodItem('kibbeh_fried', 'كبة مقلية', 250, 11.7, 20, 13.3, 60, 'حبة', slots: 'lds'),
  FoodItem('samosa_meat', 'سمبوسة لحم', 325, 10, 27.5, 20, 40, 'حبة', slots: 'lds'),
  FoodItem('warak_enab', 'ورق عنب', 173.3, 2.7, 21.3, 8.7, 150, '6 حبات', slots: 'ld'),
  FoodItem('mixed_grill', 'مشويات مشكلة', 220, 22, 2, 14, 250, 'صحن', slots: 'ld'),
  FoodItem('kebab', 'كباب لحم', 266.7, 20, 2, 20, 150, 'سيخان', slots: 'ld'),
  FoodItem('broasted', 'دجاج بروستد', 240, 18, 10, 14, 250, 'قطعتان', slots: 'ld'),
  FoodItem('steak', 'ستيك لحم', 250, 25, 0, 16.5, 200, 'قطعة', slots: 'ld'),
  FoodItem('instant_noodles', 'نودلز سريعة', 447.1, 9.4, 61.2, 17.6, 85, 'كيس', slots: 'lds'),
  FoodItem('falafel_sandwich', 'ساندويتش فلافل', 200, 6.5, 25, 8.5, 200, 'ساندويتش', slots: 'bld'),
  FoodItem('caesar_chicken', 'سلطة سيزر بالدجاج', 150, 10, 6, 9.7, 300, 'صحن', slots: 'ld'),
  FoodItem('lentil_soup', 'شوربة عدس', 70, 4.3, 10.7, 1, 300, 'صحن', slots: 'ld'),
  FoodItem('sushi', 'سوشي', 160, 6, 27.5, 2.5, 200, '8 قطع', slots: 'ld'),
  FoodItem('mutabbaq', 'مطبق لحم', 250, 10, 22.5, 13.5, 200, 'حبة', slots: 'lds'),
  FoodItem('chips', 'شيبس', 535.7, 7.1, 53.6, 35.7, 28, 'كيس صغير', slots: 's'),
  FoodItem('milk_chocolate', 'شوكولاتة بالحليب', 533.3, 6.7, 57.8, 31.1, 45, 'لوح', slots: 's'),
  FoodItem('choc_cookies', 'بسكويت بالشوكولاتة', 485.7, 5.7, 65.7, 22.9, 35, '3 حبات', slots: 's'),
  FoodItem('cake', 'كيك', 412.5, 5, 56.2, 18.8, 80, 'شريحة', slots: 's'),
  FoodItem('donut', 'دونات', 416.7, 6.7, 50, 21.7, 60, 'حبة', slots: 's'),
  FoodItem('ice_cream', 'آيس كريم', 210, 4, 25, 11, 100, 'كوب', slots: 's'),
  FoodItem('popcorn', 'فشار', 480, 12, 76, 16, 25, '3 أكواب', slots: 's'),
  FoodItem('mixed_nuts', 'مكسرات مشكلة', 600, 16.7, 20, 53.3, 30, 'حفنة', slots: 's'),
  FoodItem('peanuts', 'فول سوداني', 566.7, 23.3, 16.7, 46.7, 30, 'حفنة', slots: 's'),
  FoodItem('protein_bar', 'بروتين بار', 366.7, 33.3, 36.7, 11.7, 60, 'حبة', slots: 's'),
  FoodItem('fruit_yogurt', 'زبادي بالفواكه', 93.3, 3.3, 15.3, 2, 150, 'علبة', slots: 'bs'),
  FoodItem('grapes', 'عنب', 70, 0.7, 18, 0, 150, 'كوب', slots: 's'),
  FoodItem('watermelon', 'بطيخ', 30, 0.7, 7.7, 0, 300, 'شريحة', slots: 's'),
  FoodItem('mango', 'مانجو', 60, 1, 15, 0.5, 200, 'حبة', slots: 's'),
  FoodItem('cola', 'مشروب غازي', 42.4, 0, 11.8, 0, 330, 'علبة', slots: 'lds'),
  FoodItem('energy_drink', 'مشروب طاقة', 44.8, 0, 11.2, 0, 250, 'علبة', slots: 's'),
  FoodItem('arabic_coffee', 'قهوة عربية', 6.7, 0, 1.7, 0, 60, 'فنجانان', slots: 'bs'),
  FoodItem('tea_sugar', 'شاي بالسكر', 16, 0, 4, 0, 200, 'كوب', slots: 'bs'),
  FoodItem('cappuccino', 'كابتشينو', 43.3, 2.3, 3.7, 2.3, 300, 'حجم وسط', slots: 'bs'),
  FoodItem('latte', 'لاتيه', 54.3, 3.4, 5.1, 2, 350, 'حجم وسط', slots: 'bs'),
  FoodItem('frappuccino', 'فرابتشينو', 95, 1.5, 13.8, 3.8, 400, 'حجم وسط', slots: 's'),
  FoodItem('maamoul', 'معمول', 450, 5, 60, 22.5, 40, 'حبة', slots: 's'),
  FoodItem('kunafa', 'كنافة', 346.7, 6.7, 40, 18, 150, 'قطعة', slots: 's'),
  FoodItem('luqaimat', 'لقيمات', 350, 4, 45, 17, 100, '5 حبات', slots: 's'),
];

/// Arabic-friendly search: ignores hamza/taa-marbuta/alef-maqsura differences.
String normalizeArabic(String s) => s
    .trim()
    .toLowerCase()
    .replaceAll(RegExp('[أإآ]'), 'ا')
    .replaceAll('ة', 'ه')
    .replaceAll('ى', 'ي')
    .replaceAll(RegExp('[\u064B-\u0652]'), '');

List<FoodItem> searchFoods(String query) {
  final q = normalizeArabic(query);
  if (q.isEmpty) return kFoods;
  return kFoods.where((f) => normalizeArabic(f.name).contains(q)).toList();
}
