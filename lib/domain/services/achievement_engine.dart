import '../entities/nutrition.dart';
import '../entities/session_log.dart';

class AchievementContext {
  final List<SessionLog> sessions;
  final Map<String, int> waterByDay;
  final int waterTarget;
  final int weightIncreases;
  const AchievementContext({required this.sessions, required this.waterByDay, required this.waterTarget, required this.weightIncreases});
}

class AchievementEngine {
  static const all = <Achievement>[
    Achievement('first_workout', 'البداية', 'أكملت أول تمرين', '🚀'),
    Achievement('workouts_10', 'عشرة', 'أكملت 10 تمارين', '💪'),
    Achievement('workouts_50', 'خمسون', 'أكملت 50 تمرينًا', '🏆'),
    Achievement('week_3', 'أسبوع كامل', '3 تمارين في أسبوع واحد', '📅'),
    Achievement('streak_4w', 'ثبات', 'تمرنت 4 أسابيع متتالية', '🔥'),
    Achievement('first_pr', 'رقم قياسي', 'حققت أول رقم قياسي', '⭐'),
    Achievement('pr_10', 'آلة أرقام', '10 أرقام قياسية', '🌟'),
    Achievement('first_increase', 'أثقل', 'زاد رفّاع وزنك لأول مرة', '📈'),
    Achievement('water_7', 'مرتوي', 'حققت هدف الماء 7 أيام متتالية', '💧'),
  ];

  static Set<String> unlocked(AchievementContext c) {
    final out = <String>{};
    final n = c.sessions.length;
    if (n >= 1) out.add('first_workout');
    if (n >= 10) out.add('workouts_10');
    if (n >= 50) out.add('workouts_50');

    final byWeek = <int, int>{};
    for (final s in c.sessions) {
      final k = _weekKey(s.date);
      byWeek[k] = (byWeek[k] ?? 0) + 1;
    }
    if (byWeek.values.any((v) => v >= 3)) out.add('week_3');
    final weeks = byWeek.keys.toList()..sort();
    var run = 0, best = 0;
    for (var i = 0; i < weeks.length; i++) {
      run = (i > 0 && weeks[i] - weeks[i - 1] == 1) ? run + 1 : 1;
      if (run > best) best = run;
    }
    if (best >= 4) out.add('streak_4w');

    final prs = c.sessions.fold<int>(0, (a, s) => a + s.prs.length);
    if (prs >= 1) out.add('first_pr');
    if (prs >= 10) out.add('pr_10');
    if (c.weightIncreases >= 1) out.add('first_increase');

    final today = DateTime.now();
    var streak = 0, bestWater = 0;
    for (var i = 60; i >= 0; i--) {
      final d = today.subtract(Duration(days: i));
      final ok = (c.waterByDay[dayKey(d)] ?? 0) >= c.waterTarget;
      streak = ok ? streak + 1 : 0;
      if (streak > bestWater) bestWater = streak;
    }
    if (bestWater >= 7) out.add('water_7');
    return out;
  }

  /// Week index anchored to Saturday (2000-01-01 was a Saturday). UTC avoids DST drift.
  static int _weekKey(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2000, 1, 1)).inDays ~/ 7;
}

String dayKey(DateTime d) => '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
