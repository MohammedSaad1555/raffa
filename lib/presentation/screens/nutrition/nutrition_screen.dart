import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/theme.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/nutrition.dart';
import '../../../domain/services/achievement_engine.dart';
import '../../../domain/services/schedule_generator.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import 'add_meal_sheet.dart';

class NutritionScreen extends ConsumerStatefulWidget {
  const NutritionScreen({super.key});
  @override
  ConsumerState<NutritionScreen> createState() => _NutritionScreenState();
}

class _NutritionScreenState extends ConsumerState<NutritionScreen> {
  DateTime _day = DateTime.now();

  @override
  Widget build(BuildContext context) {
    final t = ref.watch(macroTargetsProvider);
    final meals = ref.watch(mealsProvider).where((m) => dayKey(m.time) == dayKey(_day)).toList()..sort((a, b) => a.time.compareTo(b.time));
    final kcal = meals.fold<int>(0, (a, m) => a + m.kcal);
    double sum(double Function(MealEntry) f) => meals.fold<double>(0, (a, m) => a + f(m));
    final isToday = dayKey(_day) == dayKey(DateTime.now());

    Widget macro(String name, double v, int target, Color color) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        children: [
          Row(
            children: [
              Container(width: 8, height: 8, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 6),
              Expanded(child: Text(name, style: const TextStyle(fontSize: 13))),
              Text('${v.round()} / $target غ', style: const TextStyle(fontSize: 12, color: RC.soft)),
            ],
          ),
          const SizedBox(height: 5),
          Bar(target == 0 ? 0 : v / target, height: 4, color: color),
        ],
      ),
    );

    const months = ['يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو', 'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'];
    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            Row(
              children: [
                SquareButton(Icons.chevron_right, label: 'اليوم السابق', onTap: () => setState(() => _day = _day.subtract(const Duration(days: 1)))),
                Expanded(
                  child: Column(
                    children: [
                      const Text('التغذية', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
                      Dim('${isToday ? 'اليوم' : '${_day.day}'} · ${_day.day} ${months[_day.month - 1]}', size: 12),
                    ],
                  ),
                ),
                Opacity(
                  opacity: isToday ? .35 : 1,
                  child: SquareButton(
                    Icons.chevron_left,
                    label: 'اليوم التالي',
                    onTap: isToday ? null : () => setState(() => _day = _day.add(const Duration(days: 1))),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            RCard(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    decoration: BoxDecoration(shape: BoxShape.circle, boxShadow: RC.glow(.2, 30)),
                    child: Ring(
                      size: 124,
                      stroke: 10,
                      value: t == null ? 0 : kcal / t.kcal,
                      center: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('$kcal', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w700)),
                          Dim('من ${t?.kcal ?? '—'} سعرة', size: 11),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: t == null
                        ? const SizedBox.shrink()
                        : Column(
                            children: [
                              macro('البروتين', sum((m) => m.protein), t.protein, RC.green),
                              macro('الكربوهيدرات', sum((m) => m.carbs), t.carbs, RC.carbs),
                              macro('الدهون', sum((m) => m.fat), t.fat, RC.fat),
                            ],
                          ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                const Expanded(child: Text('وجبات اليوم', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
                TextButton.icon(
                  onPressed: () => showAddMealSheet(context, _day),
                  icon: const Icon(Icons.add, size: 18),
                  label: const Text('إضافة وجبة'),
                ),
              ],
            ),
            for (final slot in MealSlot.values) _slotCard(slot, meals.where((m) => m.slot == slot).toList()),
            const SizedBox(height: 8),
            Builder(
              builder: (_) {
                final p = ref.watch(profileProvider);
                final steps = p == null ? null : ScheduleGenerator.stepsTarget(p.goal);
                final adj = p?.kcalAdjust ?? 0;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (steps != null) Dim('هدف خطواتك اليومي: $steps خطوة.', size: 12),
                    if (adj != 0)
                      Dim('عدّلنا هدف سعراتك ${adj > 0 ? '+' : '−'}${adj.abs()} حسب تغيّر وزنك.', size: 12),
                    const Dim('سجّل وزنك من «التقدم» 2–3 مرات بالأسبوع، وكل أسبوعين يعدّل رفّاع سعراتك على حسبه.', size: 12),
                    const Dim('الأهداف تقديرية حسب وزنك وهدفك ونشاطك ورياضاتك، وليست وصفة طبية.', size: 12),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _slotCard(MealSlot slot, List<MealEntry> items) {
    final total = items.fold<int>(0, (a, m) => a + m.kcal);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: RCard(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
        child: Column(
          children: [
            InkWell(
              onTap: () => showAddMealSheet(context, _day, slot: slot),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: items.isEmpty ? RC.surface2 : RC.greenDeep),
                    child: Icon(Icons.restaurant, color: items.isEmpty ? const Color(0xFF6F7A6E) : RC.green, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(slot == MealSlot.snack ? slot.label : 'وجبة ${slot.label}', style: const TextStyle(fontWeight: FontWeight.w700)),
                        Text(
                          items.isEmpty ? 'لم تسجل بعد' : items.map((m) => m.name).join(' + '),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12, color: RC.dim),
                        ),
                        if (items.isNotEmpty) Text('$total سعرة', style: const TextStyle(fontSize: 12, color: RC.green)),
                      ],
                    ),
                  ),
                  const Icon(Icons.add_circle_outline, color: RC.dim),
                ],
              ),
            ),
            for (final m in items)
              Dismissible(
                key: ValueKey(m.id),
                direction: DismissDirection.endToStart,
                background: Container(
                  alignment: AlignmentDirectional.centerEnd,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: const Icon(Icons.delete_outline, color: RC.danger),
                ),
                onDismissed: (_) => ref.read(mealsProvider.notifier).remove(m.id),
                child: Padding(
                  padding: const EdgeInsets.only(top: 10),
                  child: Row(
                    children: [
                      const SizedBox(width: 62),
                      Expanded(child: Text(m.name, style: const TextStyle(fontSize: 13))),
                      Text('${m.kcal} سعرة', style: const TextStyle(fontSize: 12, color: RC.soft)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
