import 'package:flutter/material.dart';

import '../../domain/entities/enums.dart';
import 'common.dart';

/// Bottom sheet to pick the muscles of one training day. Returns null when dismissed.
Future<Set<Muscle>?> pickMuscles(BuildContext context, {Set<Muscle> initial = const {}, String title = 'اختر عضلات اليوم'}) =>
    showModalBottomSheet<Set<Muscle>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _MusclePicker(initial: initial, title: title),
    );

class _MusclePicker extends StatefulWidget {
  final Set<Muscle> initial;
  final String title;
  const _MusclePicker({required this.initial, required this.title});
  @override
  State<_MusclePicker> createState() => _MusclePickerState();
}

class _MusclePickerState extends State<_MusclePicker> {
  late final Set<Muscle> _sel = {...widget.initial};

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(widget.title, style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          const Dim('اختر العضلات اللي تبي تتمرنها في هذا اليوم، ورفّاع يختار لها التمارين والأوزان.', size: 13),
          const SizedBox(height: 12),
          MuscleChips(selected: _sel, onChanged: () => setState(() {})),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _sel.isEmpty ? null : () => Navigator.pop(context, _sel),
              child: Text(_sel.isEmpty ? 'اختر عضلة وحدة على الأقل' : 'تم (${_sel.length})'),
            ),
          ),
        ],
      ),
    ),
  );
}

/// The 10 muscles as toggle pills, plus a «كل الجسم» shortcut. Mutates [selected].
class MuscleChips extends StatelessWidget {
  final Set<Muscle> selected;
  final VoidCallback onChanged;
  const MuscleChips({super.key, required this.selected, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final all = selected.length == Muscle.values.length;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Pill(
          'كل الجسم',
          selected: all,
          onTap: () {
            all ? selected.clear() : selected.addAll(Muscle.values);
            onChanged();
          },
        ),
        for (final m in Muscle.values)
          Pill(
            m.label,
            selected: selected.contains(m),
            onTap: () {
              selected.contains(m) ? selected.remove(m) : selected.add(m);
              onChanged();
            },
          ),
      ],
    );
  }
}
