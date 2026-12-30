import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/services/load_math.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/exercise_video.dart';

class ExerciseDetailScreen extends ConsumerWidget {
  final String id;

  /// Set when opened from a day's edit screen: "add" goes straight to that day.
  final int? day;
  const ExerciseDetailScreen({super.key, required this.id, this.day});

  Future<void> _add(BuildContext context, WidgetRef ref) async {
    final plan = ref.read(planProvider);
    if (plan == null || plan.days.isEmpty) {
      toast(context, 'ابنِ جدولك أولًا عشان تضيف تمارين');
      return;
    }
    var target = day;
    target ??= await showModalBottomSheet<int>(
      context: context,
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          children: [
            Text('أضف إلى أي يوم؟', style: Theme.of(ctx).textTheme.titleMedium),
            const Dim('رفّاع يحط المجموعات والعدات والوزن المناسب لك.', size: 13),
            const SizedBox(height: 8),
            for (final d in Weekdays.order.where((d) => plan.days[d] != null))
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(Weekdays.name(d), style: const TextStyle(fontWeight: FontWeight.w600)),
                subtitle: Text(plan.days[d]!.type.label, style: const TextStyle(color: RC.dim)),
                trailing: Icon(
                  plan.days[d]!.exercises.any((e) => e.exerciseId == id) ? Icons.check : Icons.add,
                  color: RC.green,
                ),
                onTap: () => Navigator.pop(ctx, d),
              ),
          ],
        ),
      ),
    );
    if (target == null || !context.mounted) return;
    if (plan.days[target]?.exercises.any((e) => e.exerciseId == id) ?? false) {
      toast(context, 'التمرين موجود في ${Weekdays.name(target)}');
      return;
    }
    final w = await ref.read(actionsProvider).addToDay(target, id);
    if (!context.mounted) return;
    toast(context, w.isEmpty ? 'أضفناه إلى ${Weekdays.name(target)}' : 'أضفناه. تنبيه: ${w.first}');
    if (day != null) {
      // Back to the day being edited (detail → library → day).
      if (context.canPop()) context.pop();
      if (context.mounted && context.canPop()) context.pop();
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final catalog = ref.watch(catalogProvider);
    final ex = catalog.byId(id);
    if (ex == null) return const Scaffold(body: Center(child: Dim('التمرين غير موجود')));
    final p = ref.watch(profileProvider);
    final alts = p == null ? const [] : catalog.alternativesFor(ex, p.availableEquipment, p.injuries);
    final history = [
      for (final s in ref.watch(sessionsProvider))
        for (final l in s.exercises.where((l) => l.exerciseId == id && l.doneSets.isNotEmpty))
          (
            s.date,
            ex.isLoaded
                ? l.doneSets.map((x) => epley(x.weightKg ?? 0, x.reps)).reduce((a, b) => a > b ? a : b)
                : l.doneSets.map((x) => x.reps.toDouble()).reduce((a, b) => a > b ? a : b),
          ),
    ];
    final equipment = ex.bodyweightOnly ? 'بدون معدات' : ex.options.map((o) => o.map((e) => e.label).join(' + ')).join(' أو ');

    Widget chips(List<Muscle> ms, bool primary) =>
        Wrap(spacing: 8, runSpacing: 8, children: [for (final m in ms) Pill(m.label, selected: primary)]);

    return Scaffold(
      appBar: const TitleBar('تفاصيل التمرين'),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: FilledButton.icon(
          onPressed: () => _add(context, ref),
          icon: const Icon(Icons.add),
          label: const Text('أضف إلى تمريني'),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
        children: [
          Text(ex.nameAr, textAlign: TextAlign.center, style: const TextStyle(fontSize: 23, fontWeight: FontWeight.w700)),
          Dim(ex.primary.map((m) => m.label).join(' · '), size: 13, align: TextAlign.center),
          const SizedBox(height: 12),
          ExerciseVideo(ex, height: 220),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: Dim(ex.nameEn)),
              for (var i = 1; i <= 3; i++)
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 4),
                  child: Icon(Icons.circle, size: 9, color: i <= ex.difficulty ? RC.green : RC.line),
                ),
            ],
          ),
          const SectionTitle('العضلات المستهدفة'),
          chips(ex.primary, true),
          if (ex.secondary.isNotEmpty) ...[const SectionTitle('العضلات الثانوية'), chips(ex.secondary, false)],
          const SectionTitle('المعدات'),
          Text(equipment),
          const SectionTitle('طريقة الأداء'),
          for (var i = 0; i < ex.steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  CircleAvatar(
                    radius: 12,
                    backgroundColor: RC.greenDeep,
                    child: Text('${i + 1}', style: const TextStyle(color: RC.green, fontSize: 12)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(ex.steps[i], style: const TextStyle(height: 1.5))),
                ],
              ),
            ),
          const SectionTitle('أخطاء شائعة'),
          for (final m in ex.mistakes)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.close, size: 18, color: RC.danger),
                  const SizedBox(width: 8),
                  Expanded(child: Text(m, style: const TextStyle(height: 1.5))),
                ],
              ),
            ),
          if (history.length >= 2) ...[
            SectionTitle(ex.isLoaded ? 'تطور قوتك (1RM تقديري)' : 'تطور العدات'),
            SizedBox(height: 180, child: _MiniLine(points: [for (final h in history) h.$2])),
          ],
          if (alts.isNotEmpty) ...[
            const SectionTitle('بدائل'),
            for (final a in alts)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(a.nameAr),
                trailing: const Icon(Icons.chevron_left, color: RC.dim),
                onTap: () => context.push('/exercise/${a.id}'),
              ),
          ],
        ],
      ),
    );
  }
}

class _MiniLine extends StatelessWidget {
  final List<double> points;
  const _MiniLine({required this.points});
  @override
  Widget build(BuildContext context) => LineChart(
    LineChartData(
      gridData: const FlGridData(show: false),
      borderData: FlBorderData(show: false),
      titlesData: const FlTitlesData(show: false),
      lineTouchData: const LineTouchData(enabled: true),
      lineBarsData: [
        LineChartBarData(
          spots: [for (var i = 0; i < points.length; i++) FlSpot(i.toDouble(), double.parse(points[i].toStringAsFixed(1)))],
          isCurved: true,
          color: RC.green,
          barWidth: 3,
          dotData: const FlDotData(show: false),
          belowBarData: BarAreaData(show: true, color: RC.green.withOpacity(.12)),
        ),
      ],
    ),
  );
}
