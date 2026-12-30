import 'package:flutter/cupertino.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';

/// iPhone: the native iOS wheel, unchanged.
/// Android: our own picker with "AM (صباحًا)" / "PM (مساءً)" so the period is clear in Arabic.
Future<TimeOfDay?> pickTrainingTime(BuildContext context, TimeOfDay initial) {
  if (defaultTargetPlatform == TargetPlatform.iOS) return _pickIOS(context, initial);
  return showModalBottomSheet<TimeOfDay>(
    context: context,
    builder: (_) => _AndroidTimeSheet(initial: initial),
  );
}

Future<TimeOfDay?> _pickIOS(BuildContext context, TimeOfDay initial) async {
  var value = initial;
  final ok = await showCupertinoModalPopup<bool>(
    context: context,
    builder: (ctx) => Container(
      height: 300,
      color: CupertinoColors.systemBackground.resolveFrom(ctx),
      child: Column(
        children: [
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: CupertinoButton(child: const Text('تم'), onPressed: () => Navigator.pop(ctx, true)),
          ),
          Expanded(
            child: CupertinoDatePicker(
              mode: CupertinoDatePickerMode.time,
              initialDateTime: DateTime(2000, 1, 1, initial.hour, initial.minute),
              onDateTimeChanged: (d) => value = TimeOfDay(hour: d.hour, minute: d.minute),
            ),
          ),
        ],
      ),
    ),
  );
  return ok == true ? value : null;
}

class _AndroidTimeSheet extends StatefulWidget {
  final TimeOfDay initial;
  const _AndroidTimeSheet({required this.initial});
  @override
  State<_AndroidTimeSheet> createState() => _AndroidTimeSheetState();
}

class _AndroidTimeSheetState extends State<_AndroidTimeSheet> {
  late int _h = widget.initial.hour;
  late int _m = widget.initial.minute;

  int get _h12 => _h % 12 == 0 ? 12 : _h % 12;
  bool get _am => _h < 12;

  void _addMinutes(int d) => setState(() {
    final t = (_h * 60 + _m + d) % 1440;
    final v = t < 0 ? t + 1440 : t;
    _h = v ~/ 60;
    _m = v % 60;
  });

  Widget _column(String label, String value, VoidCallback up, VoidCallback down) => Expanded(
    child: Column(
      children: [
        IconButton.filledTonal(onPressed: up, icon: const Icon(Icons.keyboard_arrow_up), tooltip: 'زد $label'),
        Text(value, style: const TextStyle(fontSize: 40, fontWeight: FontWeight.w700, fontFeatures: [FontFeature.tabularFigures()])),
        Text(label, style: const TextStyle(color: RC.dim, fontSize: 12)),
        IconButton.filledTonal(onPressed: down, icon: const Icon(Icons.keyboard_arrow_down), tooltip: 'أنقص $label'),
      ],
    ),
  );

  Widget _period(String label, bool on, VoidCallback onTap) => Expanded(
    child: GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: on ? RC.green : RC.surface,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: on ? RC.green : RC.line),
        ),
        child: Text(label, style: TextStyle(fontWeight: FontWeight.w700, color: on ? RC.onGreen : RC.text)),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('وقت التمرين', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
          const SizedBox(height: 16),
          Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                _column('الساعة', '$_h12', () => setState(() => _h = (_h + 1) % 24), () => setState(() => _h = (_h + 23) % 24)),
                const Padding(padding: EdgeInsets.only(bottom: 24), child: Text(':', style: TextStyle(fontSize: 36, fontWeight: FontWeight.w700))),
                _column('الدقيقة', _m.toString().padLeft(2, '0'), () => _addMinutes(5), () => _addMinutes(-5)),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              _period('AM (صباحًا)', _am, () => setState(() => _h = _am ? _h : _h - 12)),
              const SizedBox(width: 10),
              _period('PM (مساءً)', !_am, () => setState(() => _h = _am ? _h + 12 : _h)),
            ],
          ),
          const SizedBox(height: 16),
          FilledButton(onPressed: () => Navigator.pop(context, TimeOfDay(hour: _h, minute: _m)), child: const Text('تم')),
        ],
      ),
    ),
  );
}
