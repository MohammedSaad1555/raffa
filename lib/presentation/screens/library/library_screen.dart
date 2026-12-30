import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../data/content/food_data.dart' show normalizeArabic;
import '../../../domain/entities/enums.dart';
import '../../../domain/entities/exercise.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';

/// Browse the full exercise library. Defaults to what the user can actually do
/// with their equipment and injuries, so beginners aren't shown things they can't use.
class LibraryScreen extends ConsumerStatefulWidget {
  /// When opened from a day's edit screen, exercises are added straight to that day.
  final int? day;
  const LibraryScreen({super.key, this.day});
  @override
  ConsumerState<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends ConsumerState<LibraryScreen> {
  var _query = '';
  Muscle? _muscle;
  var _onlyMine = true;

  @override
  Widget build(BuildContext context) {
    final catalog = ref.watch(catalogProvider);
    final profile = ref.watch(profileProvider);
    bool usable(Exercise e) => profile == null || catalog.usable(e, profile.availableEquipment, profile.injuries);
    final q = normalizeArabic(_query);
    final list = catalog.all
        .where((e) => _muscle == null || e.primary.contains(_muscle) || e.secondary.contains(_muscle))
        .where((e) => q.isEmpty || normalizeArabic(e.nameAr).contains(q) || e.nameEn.toLowerCase().contains(q))
        .where((e) => !_onlyMine || usable(e))
        .toList()
      ..sort((a, b) {
        final d = a.difficulty.compareTo(b.difficulty);
        return d != 0 ? d : a.nameAr.compareTo(b.nameAr);
      });

    return Scaffold(
      appBar: TitleBar(widget.day == null ? 'التمارين' : 'أضف تمرين لـ${Weekdays.name(widget.day!)}'),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
            child: TextField(
              decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'ابحث باسم التمرين'),
              onChanged: (v) => setState(() => _query = v),
            ),
          ),
          SizedBox(
            height: 44,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                Pill('الكل', selected: _muscle == null, onTap: () => setState(() => _muscle = null)),
                for (final m in Muscle.values)
                  Padding(
                    padding: const EdgeInsetsDirectional.only(start: 8),
                    child: Pill(m.label, selected: _muscle == m, onTap: () => setState(() => _muscle = _muscle == m ? null : m)),
                  ),
              ],
            ),
          ),
          if (profile != null)
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(horizontal: 20),
              value: _onlyMine,
              onChanged: (v) => setState(() => _onlyMine = v),
              title: const Text('المناسب لمعداتي وحالتي فقط'),
            ),
          Expanded(
            child: list.isEmpty
                ? const Center(child: Dim('لا توجد تمارين بهذا البحث'))
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 32),
                    itemCount: list.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, i) => _ExerciseRow(list[i], usable: usable(list[i]), day: widget.day),
                  ),
          ),
        ],
      ),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  final Exercise ex;
  final bool usable;
  final int? day;
  const _ExerciseRow(this.ex, {required this.usable, this.day});

  @override
  Widget build(BuildContext context) => RCard(
        padding: const EdgeInsets.all(14),
        onTap: () => context.push('/exercise/${ex.id}${day != null ? '?day=$day' : ''}'),
        child: Row(
          children: [
            const IconBox(Icons.fitness_center, active: true, size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(ex.nameAr, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                  const SizedBox(height: 4),
                  Dim(ex.primary.map((m) => m.label).join('، '), size: 13),
                  if (!usable) const Dim('غير مناسب لمعداتك أو إصابتك', size: 12),
                ],
              ),
            ),
            Column(
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (var d = 1; d <= 3; d++)
                      Padding(
                        padding: const EdgeInsetsDirectional.only(start: 3),
                        child: Icon(Icons.circle, size: 7, color: d <= ex.difficulty ? RC.green : RC.line),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                const Icon(Icons.chevron_left, color: RC.dim),
              ],
            ),
          ],
        ),
      );
}
