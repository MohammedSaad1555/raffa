import '../entities/enums.dart';
import '../entities/user_profile.dart';
import 'nutrition_calculator.dart';

class CalorieReview {
  /// Change to the daily calorie target (0 = on track).
  final int delta;
  final String message;

  /// Weight change in % of body weight per week (negative = losing).
  final double weeklyRatePct;
  const CalorieReview(this.delta, this.message, this.weeklyRatePct);
}

/// Every two weeks, compares the average weight of the last 7 days with the 7 days before
/// and nudges the calorie target so the user keeps moving toward the goal at a healthy pace.
/// Pure logic: the caller stores the new kcalAdjust and the review date.
class CalorieAdjuster {
  static const reviewEveryDays = 14;
  static const maxAdjust = 500;

  static CalorieReview? review(UserProfile p, Map<String, double> weights, DateTime now) {
    final since = p.kcalReviewedAt ?? p.createdAt;
    if (now.difference(since).inDays < reviewEveryDays) return null;
    final today = DateTime(now.year, now.month, now.day);
    double? avg(int fromAgo, int toAgo) {
      final v = <double>[];
      for (final e in weights.entries) {
        final d = DateTime.tryParse(e.key);
        if (d == null) continue;
        final ago = today.difference(DateTime(d.year, d.month, d.day)).inDays;
        if (ago >= toAgo && ago <= fromAgo) v.add(e.value);
      }
      return v.isEmpty ? null : v.reduce((a, b) => a + b) / v.length;
    }

    final recent = avg(6, 0), previous = avg(13, 7);
    if (recent == null || previous == null || previous <= 0) return null;
    final rate = (recent - previous) / previous * 100;
    final pct = rate.abs().toStringAsFixed(1);

    final (int want, String why) = switch (p.goal) {
      Goal.fatLoss when rate > -0.25 => (-150, 'وزنك ما نزل تقريبًا آخر أسبوعين'),
      Goal.fatLoss when rate < -1.0 => (150, 'تنزل بسرعة زيادة ($pct% من وزنك بالأسبوع) وهذا ممكن يأكل من عضلك'),
      Goal.fatLoss => (0, 'تنزل بمعدل ممتاز ($pct% بالأسبوع)'),
      Goal.muscle when rate < 0.1 => (150, 'وزنك ما زاد آخر أسبوعين، والعضل يحتاج أكل زيادة يبني منه'),
      Goal.muscle when rate > 0.6 => (-150, 'وزنك يزيد بسرعة ($pct% بالأسبوع)، وأغلب هذا يكون دهون'),
      Goal.muscle => (0, 'وزنك يزيد بهدوء، وهذا المطلوب لبناء عضل نظيف'),
      Goal.strength when rate < -0.25 => (100, 'وزنك ينزل، والقوة تحتاج طاقة كافية'),
      Goal.strength when rate > 0.6 => (-100, 'وزنك يزيد بسرعة أكثر من اللازم'),
      Goal.strength => (0, 'وزنك ثابت تقريبًا، وهذا ممتاز للقوة'),
      Goal.recomp when rate > 0.1 => (-100, 'وزنك يزيد، والتنشيف يحتاج عجز بسيط'),
      Goal.recomp when rate < -0.7 => (100, 'تنزل بسرعة زيادة ($pct% بالأسبوع)، والعضل يحتاج طاقة عشان ينبني'),
      Goal.recomp => (0, 'وزنك ينزل ببطء أو ثابت، وهذا المطلوب للتنشيف مع بناء العضل'),
      Goal.fitness when rate > 0.5 => (-100, 'وزنك يزيد'),
      Goal.fitness when rate < -0.5 => (100, 'وزنك ينزل وهدفك مو خسارة وزن'),
      Goal.fitness => (0, 'وزنك ثابت'),
    };

    if (want == 0) return CalorieReview(0, '$why. كمّل على نفس هدف السعرات.', rate);
    final next = (p.kcalAdjust + want).clamp(-maxAdjust, maxAdjust);
    // The calculator never goes below a safe floor, so measure the real change in the target.
    final before = NutritionCalculator.targets(p).kcal;
    final delta = NutritionCalculator.targets(p.copyWith(kcalAdjust: next)).kcal - before;
    if (delta.abs() < 25) {
      return want < 0
          ? CalorieReview(0, '$why، بس سعراتك عند أقل حد آمن. بدل ما تقلل أكلك، زد حركتك: خطوات أكثر أو الكارديو الخفيف بعد التمرين.', rate)
          : CalorieReview(0, '$why، بس وصلنا لأقصى تعديل. تأكد إنك تسجّل أكلك كله بدقة.', rate);
    }
    final change = delta < 0 ? 'نقّصنا ${delta.abs()} سعرة من' : 'زدنا $delta سعرة على';
    return CalorieReview(delta, '$why، ف$change هدفك اليومي.', rate);
  }
}
