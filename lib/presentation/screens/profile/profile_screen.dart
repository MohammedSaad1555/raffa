import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../domain/entities/enums.dart';
import '../../../domain/services/load_math.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';

class ProfileScreen extends ConsumerWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = ref.watch(profileProvider);
    final user = ref.watch(authStateProvider).valueOrNull;
    final isPro = ref.watch(isProProvider);
    if (p == null) return const SizedBox.shrink();

    Widget row(String k, String v) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(child: Dim(k)),
          Flexible(
            child: Text(
              v,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );

    final name = p.displayName ?? user?.name ?? 'رفّاعي';
    Widget stat(String k, String v, {bool divider = true}) => Expanded(
      child: Container(
        decoration: divider ? const BoxDecoration(border: BorderDirectional(end: BorderSide(color: RC.line))) : null,
        child: Column(
          children: [
            Dim(k, size: 12),
            const SizedBox(height: 2),
            Text(v, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
    Widget item(IconData icon, String title, VoidCallback onTap, {String? trailing}) => InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10),
        child: Row(
          children: [
            IconBox(icon, active: true),
            const SizedBox(width: 12),
            Expanded(child: Text(title, style: const TextStyle(fontSize: 15))),
            if (trailing != null) Dim(trailing, size: 13) else const Icon(Icons.chevron_left, color: RC.dim, size: 20),
          ],
        ),
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
          children: [
            Row(
              children: [
                const SizedBox(width: 44),
                const Expanded(child: Text('حسابي', textAlign: TextAlign.center, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
                SquareButton(Icons.settings_outlined, label: 'الإعدادات', onTap: () => context.push('/settings')),
              ],
            ),
            const SizedBox(height: 14),
            Center(
              child: Container(
                width: 88,
                height: 88,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xFF10180C),
                  border: Border.all(color: RC.green, width: 2),
                  boxShadow: RC.glow(.3, 30),
                ),
                child: Text(name.characters.first, style: const TextStyle(color: RC.green, fontSize: 34, fontWeight: FontWeight.w700)),
              ),
            ),
            const SizedBox(height: 10),
            Text(name, textAlign: TextAlign.center, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Dim(p.level.label, size: 13),
                const SizedBox(width: 8),
                if (isPro) const ProBadge() else const Dim('· مجاني', size: 13),
              ],
            ),
            if (user?.email != null) Center(child: Dim(user!.email!, size: 12)),
            const SizedBox(height: 16),
            RCard(
              padding: const EdgeInsets.symmetric(vertical: 14),
              child: Row(
                children: [
                  stat('العمر', '${p.age}'),
                  stat('الطول', '${p.heightCm.round()} سم'),
                  stat('الوزن', '${fmtKg(p.weightKg)} كجم', divider: false),
                ],
              ),
            ),
            const SizedBox(height: 12),
            if (!isPro)
              GestureDetector(
                onTap: () => context.push('/paywall'),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: RC.greenEdge),
                    gradient: RadialGradient(center: AlignmentDirectional.centerEnd.resolve(Directionality.of(context)), radius: 1.6, colors: [RC.green.withOpacity(.18), RC.greenTint]),
                  ),
                  child: const Row(
                    children: [
                      IconBox(Icons.star_rounded, active: true),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('جرّب رفّاع Pro', style: TextStyle(color: RC.green, fontWeight: FontWeight.w700)),
                            Dim('مدرب يتكيف مع طاقتك يوميًا', size: 12),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_left, color: RC.green),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            RCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              child: Column(
                children: [
                  item(Icons.track_changes, 'أهدافي وجدولي', () => context.push('/setup?edit=1')),
                  item(Icons.emoji_events_outlined, 'الإنجازات', () => context.push('/achievements')),
                  item(Icons.menu_book_outlined, 'مكتبة التمارين', () => context.push('/library')),
                  item(Icons.water_drop_outlined, 'الماء', () => context.push('/water')),
                  item(Icons.star_border_rounded, 'الاشتراك', () => context.push('/paywall'), trailing: isPro ? 'Pro' : 'مجاني'),
                  item(Icons.settings_outlined, 'الإعدادات', () => context.push('/settings')),
                ],
              ),
            ),
            const SectionTitle('بياناتي'),
            RCard(
              child: Column(
                children: [
                  row('الهدف', p.goal.label),
                  row('المكان', p.place.label),
                  if (p.place != Place.gym) row('المعدات', p.equipment.isEmpty ? 'وزن الجسم' : p.equipment.map((e) => e.label).join('، ')),
                  row('الأيام', '${p.daysPerWeek} أيام • ${p.sessionMinutes} دقيقة'),
                  if (p.sports.isNotEmpty) row('رياضات أخرى', p.sports.map((s) => '${s.name} (${Weekdays.name(s.weekday)})').join('، ')),
                  if (p.injuries.isNotEmpty) row('أتجنب الضغط على', p.injuries.map((i) => i.label).join('، ')),
                  if (p.focus.isNotEmpty) row('تركيز', p.focus.map((m) => m.label).join('، ')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
