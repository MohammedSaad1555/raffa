import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/theme.dart';
import '../../../domain/entities/enums.dart';
import '../../providers.dart';
import '../../widgets/brand.dart';
import '../../widgets/common.dart';
import '../../widgets/muscle_picker.dart';

/// The user designs the whole week: which days are training days and which muscles each
/// day trains. Raffa then picks the exercises, sets, reps and weights.
class WeekBuilderScreen extends ConsumerStatefulWidget {
  const WeekBuilderScreen({super.key});
  @override
  ConsumerState<WeekBuilderScreen> createState() => _WeekBuilderScreenState();
}

class _WeekBuilderScreenState extends ConsumerState<WeekBuilderScreen> {
  final _train = <int>{};
  final _sel = <int, Set<Muscle>>{};
  final _touched = <int>{};
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final plan = ref.read(planProvider);
    final gen = ref.read(scheduleGeneratorProvider);
    for (final d in Weekdays.order) {
      final s = plan?.days[d];
      _sel[d] = s == null ? <Muscle>{} : {...gen.musclesOf(s)};
      if (s != null) _train.add(d);
    }
  }

  Future<void> _save() async {
    final empty = _train.where((d) => _sel[d]!.isEmpty).toList();
    if (empty.isNotEmpty) {
      toast(context, 'اختر عضلات يوم ${Weekdays.name(empty.first)}، أو خلّه راحة.');
      return;
    }
    if (_train.isEmpty) {
      toast(context, 'اختر يوم تمرين واحد على الأقل.');
      return;
    }
    final plan = ref.read(planProvider)!;
    setState(() => _saving = true);
    final w = await ref.read(actionsProvider).setWeek({
      for (final d in _train) d: (_touched.contains(d) || plan.days[d] == null) ? _sel[d] : null,
    });
    if (!mounted) return;
    toast(context, w.isEmpty ? 'حفظنا جدولك ✅' : 'حفظنا جدولك. تنبيه: ${w.first}');
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final sports = ref.watch(profileProvider)?.sports ?? const [];
    return Scaffold(
      appBar: const TitleBar('صمّم جدولك بنفسك'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 120),
        children: [
          const Dim(
            'اختر أيام تمرينك، وحدد عضلات كل يوم. مثلًا: الأحد صدر وترايسبس وأكتاف، الثلاثاء ظهر وبايسبس. رفّاع يختار التمارين والأوزان والعدات.',
            size: 13,
          ),
          const SizedBox(height: 14),
          for (final d in Weekdays.order)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: RCard(
                padding: const EdgeInsets.fromLTRB(14, 8, 8, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(Weekdays.name(d), style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
                              Dim(
                                [
                                  _train.contains(d) ? 'يوم تمرين' : 'راحة',
                                  ...sports.where((s) => s.weekday == d).map((s) => s.name),
                                ].join(' • '),
                                size: 12,
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _train.contains(d),
                          activeTrackColor: RC.green,
                          onChanged: (v) => setState(() {
                            v ? _train.add(d) : _train.remove(d);
                            _touched.add(d);
                          }),
                        ),
                      ],
                    ),
                    if (_train.contains(d)) ...[
                      const SizedBox(height: 8),
                      MuscleChips(
                        selected: _sel[d]!,
                        onChanged: () => setState(() => _touched.add(d)),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          const SizedBox(height: 6),
          TextButton(
            onPressed: () => context.push('/plan-review?regen=1'),
            child: const Text('أو خلّ رفّاع يرتب جدولك من جديد'),
          ),
        ],
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(20, 8, 20, 12),
        child: FilledButton(
          onPressed: _saving ? null : _save,
          child: Text(_saving ? 'نحفظ...' : 'احفظ جدولي (${_train.length} أيام)'),
        ),
      ),
    );
  }
}
