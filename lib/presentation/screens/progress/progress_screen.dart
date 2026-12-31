import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../domain/entities/session_log.dart';
import '../../../domain/services/achievement_engine.dart';
import '../../../domain/services/load_math.dart';
import '../../providers.dart';
import '../../widgets/common.dart';
import '../../../core/utils/digits.dart';

class ProgressScreen extends ConsumerStatefulWidget {
  const ProgressScreen({super.key});
  @override
  ConsumerState<ProgressScreen> createState() => _ProgressScreenState();
}

class _ProgressScreenState extends ConsumerState<ProgressScreen> {
  int _tab = 0;
  String? _exerciseId;
  bool _loadingReview = false;

  static const _freeDays = 28;

  @override
  Widget build(BuildContext context) {
    final isPro = ref.watch(isProProvider);
    final all = ref.watch(sessionsProvider);
    final sessions = isPro ? all : all.where((s) => DateTime.now().difference(s.date).inDays <= _freeDays).toList();
    final unlocked = ref.watch(unlockedProvider);

    return Scaffold(
      appBar: AppBar(title: const Text('التقدم')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Row(
            children: [
              _stat('${all.length}', 'تمرين'),
              const SizedBox(width: 10),
              _stat('${_streakWeeks(all)}', 'أسابيع متتالية'),
              const SizedBox(width: 10),
              _stat('${all.fold<int>(0, (a, s) => a + s.prs.length)}', 'رقم قياسي'),
            ],
          ),
          const SizedBox(height: 12),
          RCard(
            onTap: () => context.push('/achievements'),
            child: Row(
              children: [
                const Icon(Icons.emoji_events_outlined, color: RC.green),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'الإنجازات • ${unlocked.length} من ${AchievementEngine.all.length}',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ),
                const Icon(Icons.chevron_left, color: RC.dim),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _reviewCard(isPro),
          const SizedBox(height: 16),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (i, t) in [(0, 'الأوزان'), (1, 'الالتزام'), (2, 'وزن الجسم'), (3, 'الأرقام القياسية')])
                  Padding(
                    padding: const EdgeInsetsDirectional.only(end: 8),
                    child: Pill(t, selected: _tab == i, onTap: () => setState(() => _tab = i)),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          switch (_tab) {
            0 => _liftsTab(sessions),
            1 => _adherenceTab(all),
            2 => _bodyTab(),
            _ => _prsTab(),
          },
          if (!isPro) ...[const SizedBox(height: 12), Dim('النسخة المجانية تعرض آخر 4 أسابيع. السجل الكامل في Pro.', size: 12)],
        ],
      ),
    );
  }

  Widget _stat(String v, String l) => Expanded(
    child: RCard(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      child: Column(
        children: [
          Text(v, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
          Dim(l, size: 12),
        ],
      ),
    ),
  );

  int _streakWeeks(List<SessionLog> s) {
    if (s.isEmpty) return 0;
    int key(DateTime d) => DateTime.utc(d.year, d.month, d.day).difference(DateTime.utc(2000, 1, 1)).inDays ~/ 7;
    final weeks = s.map((x) => key(x.date)).toSet();
    var k = key(DateTime.now());
    if (!weeks.contains(k)) k--; // current week may still be in progress
    var n = 0;
    while (weeks.contains(k)) {
      n++;
      k--;
    }
    return n;
  }

  Widget _reviewCard(bool isPro) {
    final review = ref.watch(coachReviewProvider);
    return RCard(
      highlight: isPro,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.auto_awesome, color: RC.green),
              SizedBox(width: 10),
              Expanded(
                child: Text('مراجعة المدرب الأسبوعية', style: TextStyle(fontWeight: FontWeight.w700)),
              ),
              ProBadge(),
            ],
          ),
          const SizedBox(height: 10),
          if (!isPro) ...[
            const Dim('رفّاع يحلل أوزانك والتزامك ونومك ومائك كل أسبوع ويقترح عليك ما يجب تغييره.'),
            const SizedBox(height: 10),
            OutlinedButton(onPressed: () => context.push('/paywall'), child: const Text('جرّب Pro')),
          ] else ...[
            if (review != null) ...[
              Text(review.headline, style: const TextStyle(fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              for (final i in review.insights)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Text('• $i', style: const TextStyle(height: 1.5)),
                ),
              for (final s in review.swaps)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(
                    'استبدل ${ref.read(catalogProvider).byId(s.exerciseId)?.nameAr} بـ${ref.read(catalogProvider).byId(s.replacementId)?.nameAr}',
                  ),
                  subtitle: Text(s.reason, style: const TextStyle(color: RC.dim)),
                  trailing: TextButton(
                    onPressed: () async {
                      await ref.read(actionsProvider).swapExercise(s.exerciseId, s.replacementId);
                      if (mounted) toast(context, 'تم التعديل في جدولك.');
                    },
                    child: const Text('طبّق'),
                  ),
                ),
              Dim('آخر تحديث: ${review.createdAt.day}/${review.createdAt.month}', size: 12),
            ],
            const SizedBox(height: 8),
            if (!ref.watch(remoteCoachProvider).available)
              const Dim('المراجعة بالذكاء الاصطناعي تحتاج ربط الخادم، وما هي مفعّلة في هذي النسخة بعد. باقي المدرب (الأوزان والجولات والراحة النشطة) شغال عادي.', size: 12)
            else
            OutlinedButton(
              onPressed:
                  _loadingReview || (review != null && DateTime.now().difference(review.createdAt).inDays < 7 && review.insights.isNotEmpty)
                  ? null
                  : () async {
                      setState(() => _loadingReview = true);
                      try {
                        await ref.read(actionsProvider).requestWeeklyReview();
                      } catch (_) {
                        if (mounted) toast(context, 'تعذر الحصول على المراجعة الآن. حاول لاحقًا.');
                      } finally {
                        if (mounted) setState(() => _loadingReview = false);
                      }
                    },
              child: Text(_loadingReview ? 'جارِ التحليل...' : (review == null ? 'احصل على مراجعتك' : 'المراجعة القادمة متاحة أسبوعيًا')),
            ),
          ],
        ],
      ),
    );
  }

  Widget _liftsTab(List<SessionLog> sessions) {
    final catalog = ref.watch(catalogProvider);
    final ids = <String>{for (final s in sessions) ...s.exercises.where((l) => l.doneSets.isNotEmpty).map((l) => l.exerciseId)}
        .where((id) => catalog.byId(id)?.isLoaded ?? false)
        .toList();
    if (ids.isEmpty) return const _Empty('أكمل أول تمرين لترى تطور أوزانك هنا.');
    final id = ids.contains(_exerciseId) ? _exerciseId! : ids.first;
    final pts = <FlSpot>[];
    var i = 0;
    for (final s in sessions) {
      for (final l in s.exercises.where((l) => l.exerciseId == id && l.doneSets.isNotEmpty)) {
        final top = l.doneSets.map((x) => x.weightKg ?? 0).reduce((a, b) => a > b ? a : b);
        pts.add(FlSpot((i++).toDouble(), top));
      }
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        DropdownButtonFormField<String>(
          value: id,
          dropdownColor: RC.surface2,
          items: [for (final x in ids) DropdownMenuItem(value: x, child: Text(catalog.byId(x)!.nameAr))],
          onChanged: (v) => setState(() => _exerciseId = v),
        ),
        const SizedBox(height: 16),
        SizedBox(height: 220, child: _line(pts, 'كجم')),
      ],
    );
  }

  Widget _adherenceTab(List<SessionLog> all) {
    final plan = ref.watch(planProvider);
    final perWeek = plan?.trainingDays ?? 3;
    final now = DateTime.now();
    final sinceSat = (now.weekday + 1) % 7;
    final thisSat = DateTime(now.year, now.month, now.day).subtract(Duration(days: sinceSat));
    final weeks = List.generate(8, (i) => thisSat.subtract(Duration(days: 7 * (7 - i))));
    final counts = [for (final w in weeks) all.where((s) => !s.date.isBefore(w) && s.date.isBefore(w.add(const Duration(days: 7)))).length];
    final done = counts.take(7).fold<int>(0, (a, b) => a + b);
    final pct = (done / (perWeek * 7) * 100).clamp(0, 100).round();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('$pct%', style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w700)),
        const Dim('نسبة الالتزام آخر 7 أسابيع'),
        const SizedBox(height: 16),
        SizedBox(
          height: 180,
          child: BarChart(
            BarChartData(
              maxY: (perWeek + 1).toDouble(),
              gridData: const FlGridData(show: false),
              borderData: FlBorderData(show: false),
              titlesData: const FlTitlesData(show: false),
              extraLinesData: ExtraLinesData(
                horizontalLines: [
                  HorizontalLine(y: perWeek.toDouble(), color: RC.dim, dashArray: [4, 4], strokeWidth: 1),
                ],
              ),
              barGroups: [
                for (var i = 0; i < 8; i++)
                  BarChartGroupData(
                    x: i,
                    barRods: [
                      BarChartRodData(
                        toY: counts[i].toDouble(),
                        color: counts[i] >= perWeek ? RC.green : RC.greenDeep,
                        width: 22,
                        borderRadius: BorderRadius.circular(6),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        const Dim('الخط المتقطع = هدفك الأسبوعي. العمود الأخير = هذا الأسبوع.', size: 12),
      ],
    );
  }

  Widget _bodyTab() {
    final bw = ref.watch(bodyWeightProvider);
    final entries = bw.entries.toList()..sort((a, b) => a.key.compareTo(b.key));
    final pts = [for (var i = 0; i < entries.length; i++) FlSpot(i.toDouble(), entries[i].value)];
    final current = ref.watch(profileProvider)?.weightKg;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '${fmtKg(entries.isNotEmpty ? entries.last.value : current)} كجم',
              style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
            ),
            const Spacer(),
            FilledButton.tonal(
              onPressed: () => _logWeight(entries.isNotEmpty ? entries.last.value : current),
              style: FilledButton.styleFrom(backgroundColor: RC.surface2, foregroundColor: RC.text),
              child: const Text('سجّل وزنك'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (pts.length < 2)
          const _Empty('سجّل وزنك مرة أسبوعيًا في نفس الوقت لترى المنحنى.')
        else
          SizedBox(height: 200, child: _line(pts, 'كجم')),
      ],
    );
  }

  Future<void> _logWeight(double? current) async {
    final c = TextEditingController(text: current == null ? '' : fmtKg(current));
    final v = await showDialog<double>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: RC.surface,
        title: const Text('وزنك اليوم'),
        content: TextField(
          controller: c,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [const ArabicDigitsFormatter(), FilteringTextInputFormatter.allow(RegExp(r'[0-9.]'))],
          decoration: const InputDecoration(suffixText: 'كجم'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(ctx, double.tryParse(c.text)), child: const Text('حفظ')),
        ],
      ),
    );
    if (v == null) return;
    if (v < 35 || v > 250) {
      if (mounted) toast(context, 'أدخل وزنًا بين 35 و250 كجم');
      return;
    }
    final msg = await ref.read(bodyWeightProvider.notifier).log(v);
    if (!mounted) return;
    if (msg == null) {
      toast(context, 'سجّلنا وزنك. سجّله 2–3 مرات بالأسبوع، وكل أسبوعين يراجع رفّاع أكلك على حسبه.');
      return;
    }
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('مراجعة الأسبوعين'),
        content: Text(msg),
        actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('تمام'))],
      ),
    );
  }

  Widget _prsTab() {
    final states = ref.watch(statesProvider);
    final catalog = ref.watch(catalogProvider);
    final list = states.values.where((s) => s.bestE1rm > 0 || s.bestReps > 0).toList()..sort((a, b) => b.bestE1rm.compareTo(a.bestE1rm));
    if (list.isEmpty) return const _Empty('أرقامك القياسية ستظهر هنا بعد أول تمرين.');
    return Column(
      children: [
        for (final s in list)
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(catalog.byId(s.exerciseId)?.nameAr ?? s.exerciseId),
            subtitle: Dim(s.bestE1rm > 0 ? 'القوة القصوى التقديرية' : 'أعلى عدد عدات', size: 12),
            trailing: Text(
              s.bestE1rm > 0 ? '${fmtKg(s.bestE1rm)} كجم' : '${s.bestReps}',
              style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            onTap: () => context.push('/exercise/${s.exerciseId}'),
          ),
      ],
    );
  }

  Widget _line(List<FlSpot> pts, String unit) => LineChart(
    LineChartData(
      gridData: FlGridData(
        show: true,
        drawVerticalLine: false,
        getDrawingHorizontalLine: (_) => const FlLine(color: RC.line, strokeWidth: 1),
      ),
      borderData: FlBorderData(show: false),
      titlesData: FlTitlesData(
        topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        bottomTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
        rightTitles: AxisTitles(
          sideTitles: SideTitles(
            showTitles: true,
            reservedSize: 40,
            getTitlesWidget: (v, _) => Text(fmtKg(v), style: const TextStyle(fontSize: 11, color: RC.dim)),
          ),
        ),
      ),
      lineBarsData: [
        LineChartBarData(
          spots: pts,
          isCurved: true,
          preventCurveOverShooting: true,
          color: RC.green,
          barWidth: 3,
          dotData: FlDotData(show: pts.length < 15),
          belowBarData: BarAreaData(show: true, color: RC.green.withOpacity(.1)),
        ),
      ],
    ),
  );
}

class _Empty extends StatelessWidget {
  final String text;
  const _Empty(this.text);
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 40),
    child: Column(
      children: [
        const Icon(Icons.show_chart, color: RC.line, size: 48),
        const SizedBox(height: 10),
        Dim(text, align: TextAlign.center),
      ],
    ),
  );
}
