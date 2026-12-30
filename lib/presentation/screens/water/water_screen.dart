import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/services/achievement_engine.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';

class WaterScreen extends ConsumerWidget {
  const WaterScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final water = ref.watch(waterProvider);
    final target = ref.watch(waterTargetProvider);
    final ml = water[dayKey(DateTime.now())] ?? 0;
    final settings = ref.watch(settingsProvider);
    final now = DateTime.now();
    final last7 = List.generate(7, (i) => now.subtract(Duration(days: 6 - i)));

    void add(int v) {
      HapticFeedback.lightImpact();
      ref.read(waterProvider.notifier).add(v);
    }

    return Scaffold(
      appBar: const TitleBar('الماء'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          Center(
            child: Ring(
              color: RC.water,
              value: ml / target,
              size: 210,
              center: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text((ml / 1000).toStringAsFixed(2), style: const TextStyle(fontSize: 38, fontWeight: FontWeight.w700)),
                  Dim('من ${(target / 1000).toStringAsFixed(1)} لتر', size: 14),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Center(child: Dim(ml >= target ? 'أحسنت! حققت هدفك اليوم 💧' : 'باقي ${((target - ml) / 1000).toStringAsFixed(2)} لتر')),
          const SizedBox(height: 22),
          Row(
            children: [
              for (final v in [250, 500, 750]) ...[
                Expanded(
                  child: FilledButton.tonal(
                    onPressed: () => add(v),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(56),
                      backgroundColor: RC.surface2,
                      foregroundColor: RC.text,
                    ),
                    child: Text('+$v مل'),
                  ),
                ),
                if (v != 750) const SizedBox(width: 10),
              ],
            ],
          ),
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              onPressed: ml > 0 ? () => add(-250) : null,
              icon: const Icon(Icons.undo, size: 18),
              label: const Text('تراجع 250 مل'),
            ),
          ),
          const SectionTitle('آخر 7 أيام'),
          SizedBox(
            height: 160,
            child: BarChart(
              BarChartData(
                maxY: [target.toDouble(), ...last7.map((d) => (water[dayKey(d)] ?? 0).toDouble())].reduce((a, b) => a > b ? a : b) * 1.1,
                gridData: const FlGridData(show: false),
                borderData: FlBorderData(show: false),
                titlesData: FlTitlesData(
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (v, _) => Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(Weekdays.short(last7[v.toInt()].weekday), style: const TextStyle(fontSize: 11, color: RC.dim)),
                      ),
                    ),
                  ),
                ),
                barGroups: [
                  for (var i = 0; i < 7; i++)
                    BarChartGroupData(
                      x: i,
                      barRods: [
                        BarChartRodData(
                          toY: (water[dayKey(last7[i])] ?? 0).toDouble(),
                          color: (water[dayKey(last7[i])] ?? 0) >= target ? RC.green : RC.greenDeep,
                          width: 18,
                          borderRadius: BorderRadius.circular(6),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
          const SectionTitle('التذكيرات'),
          if (kIsWeb)
            const Padding(
              padding: EdgeInsets.only(bottom: 8),
              child: Dim('نسخة الويب ما ترسل تذكيرات حاليًا. افتح رفّاع واضغط + كل ما تشرب.', size: 12),
            ),
          RCard(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            child: Column(
              children: [
                SwitchListTile(
                  value: settings.waterReminders,
                  title: const Text('ذكّرني بشرب الماء'),
                  subtitle: Dim('من 9 صباحًا حتى 9 مساءً، كل ${settings.waterInterval} ساعات', size: 13),
                  onChanged: (v) async {
                    await ref.read(settingsProvider.notifier).update(settings.copyWith(waterReminders: v));
                    await ref.read(notificationsProvider).scheduleWater(enabled: v, intervalHours: settings.waterInterval);
                  },
                ),
                if (settings.waterReminders)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Wrap(
                      spacing: 8,
                      children: [
                        for (final h in [1, 2, 3])
                          Pill(
                            'كل $h س',
                            selected: settings.waterInterval == h,
                            onTap: () async {
                              await ref.read(settingsProvider.notifier).update(settings.copyWith(waterInterval: h));
                              await ref.read(notificationsProvider).scheduleWater(enabled: true, intervalHours: h);
                            },
                          ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const Dim('الهدف محسوب من وزنك (35 مل لكل كجم) مع زيادة في أيام التمرين.', size: 12),
        ],
      ),
    );
  }
}
