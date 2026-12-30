import 'dart:math';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';
import '../../domain/entities/exercise.dart';

class RCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final Color? color;
  final bool highlight;
  const RCard({super.key, required this.child, this.padding = const EdgeInsets.all(18), this.onTap, this.color, this.highlight = false});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: color ?? RC.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(RC.r),
        side: BorderSide(color: highlight ? RC.green.withOpacity(.5) : RC.line),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const SectionTitle(this.text, {super.key, this.trailing});
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: 24, bottom: 10),
    child: Row(
      children: [
        Expanded(child: Text(text, style: Theme.of(context).textTheme.titleMedium)),
        if (trailing != null) trailing!,
      ],
    ),
  );
}

class Dim extends StatelessWidget {
  final String text;
  final double size;
  final TextAlign? align;
  const Dim(this.text, {super.key, this.size = 14, this.align});
  @override
  Widget build(BuildContext context) => Text(
    text,
    textAlign: align,
    style: TextStyle(color: RC.dim, fontSize: size, height: 1.5),
  );
}

class ProBadge extends StatelessWidget {
  const ProBadge({super.key});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
    decoration: BoxDecoration(color: RC.greenDeep, borderRadius: BorderRadius.circular(8)),
    child: const Text(
      'Pro',
      style: TextStyle(color: RC.green, fontSize: 12, fontWeight: FontWeight.w700),
    ),
  );
}

/// Selectable tile for single/multi choice questions.
class ChoiceTile extends StatelessWidget {
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;
  const ChoiceTile({super.key, required this.title, this.subtitle, required this.selected, required this.onTap, this.icon});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        decoration: BoxDecoration(
          color: selected ? RC.greenDeep : RC.surface,
          borderRadius: BorderRadius.circular(RC.rSmall),
          border: Border.all(color: selected ? RC.green : RC.line, width: selected ? 1.5 : 1),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(RC.rSmall),
          onTap: () {
            HapticFeedback.selectionClick();
            onTap();
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
            child: Row(
              children: [
                if (icon != null) ...[Icon(icon, color: selected ? RC.green : RC.dim), const SizedBox(width: 12)],
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 16)),
                      if (subtitle != null) Dim(subtitle!, size: 13),
                    ],
                  ),
                ),
                AnimatedOpacity(
                  opacity: selected ? 1 : 0,
                  duration: const Duration(milliseconds: 150),
                  child: const Icon(Icons.check_circle, color: RC.green),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class Pill extends StatelessWidget {
  final String text;
  final bool selected;
  final VoidCallback? onTap;
  const Pill(this.text, {super.key, this.selected = false, this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: onTap == null
        ? null
        : () {
            HapticFeedback.selectionClick();
            onTap!();
          },
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
      decoration: BoxDecoration(
        color: selected ? RC.green : RC.surface,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: selected ? RC.green : RC.line),
      ),
      child: Text(
        text,
        style: TextStyle(color: selected ? RC.onGreen : RC.text, fontWeight: FontWeight.w600, fontSize: 14),
      ),
    ),
  );
}

/// Circular progress ring used for water and calories.
class Ring extends StatelessWidget {
  final double value; // 0..1+
  final double size;
  final double stroke;
  final Widget center;
  final Color color;
  const Ring({super.key, required this.value, this.size = 180, this.stroke = 14, required this.center, this.color = RC.green});

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
    duration: const Duration(milliseconds: 600),
    curve: Curves.easeOutCubic,
    builder: (_, v, __) => SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(v, stroke, color),
        child: Center(child: center),
      ),
    ),
  );
}

class _RingPainter extends CustomPainter {
  final double v;
  final double stroke;
  final Color color;
  _RingPainter(this.v, this.stroke, this.color);
  @override
  void paint(Canvas c, Size s) {
    final rect = Offset.zero & s;
    final r = rect.deflate(stroke / 2);
    c.drawArc(
      r,
      0,
      2 * pi,
      false,
      Paint()
        ..color = RC.surface2
        ..style = PaintingStyle.stroke
        ..strokeWidth = stroke,
    );
    c.drawArc(
      r,
      -pi / 2,
      2 * pi * v,
      false,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = stroke,
    );
  }

  @override
  bool shouldRepaint(_RingPainter o) => o.v != v || o.color != color;
}

class Bar extends StatelessWidget {
  final double value;
  final double height;
  final Color color;
  const Bar(this.value, {super.key, this.height = 8, this.color = RC.green});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(height),
    child: TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value.clamp(0, 1).toDouble()),
      duration: const Duration(milliseconds: 500),
      builder: (_, v, __) => LinearProgressIndicator(value: v, minHeight: height, backgroundColor: RC.surface2, color: color),
    ),
  );
}

/// Exercise image from Cloud Storage with a graceful fallback (media is uploaded separately).
class ExerciseMedia extends StatefulWidget {
  final Exercise exercise;
  final double height;
  const ExerciseMedia(this.exercise, {super.key, this.height = 180});
  @override
  State<ExerciseMedia> createState() => _ExerciseMediaState();
}

class _ExerciseMediaState extends State<ExerciseMedia> {
  static final _cache = <String, String?>{};
  String? _url;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = widget.exercise.id;
    if (_cache.containsKey(id)) {
      setState(() => _url = _cache[id]);
      return;
    }
    try {
      final url = await FirebaseStorage.instance.ref(widget.exercise.imagePath).getDownloadURL();
      _cache[id] = url;
      if (mounted) setState(() => _url = url);
    } catch (_) {
      _cache[id] = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(RC.rSmall),
      child: Container(
        height: widget.height,
        width: double.infinity,
        color: RC.surface2,
        child: _url == null
            ? Center(
                child: Icon(Icons.fitness_center, size: widget.height / 3.5, color: RC.line),
              )
            : Image.network(
                _url!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(Icons.fitness_center, color: RC.line),
              ),
      ),
    );
  }
}

/// +/- stepper for reps and weights.
class Stepper2 extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  const Stepper2({super.key, required this.label, required this.value, required this.onMinus, required this.onPlus});
  @override
  Widget build(BuildContext context) => Column(
    children: [
      Dim(label, size: 12),
      const SizedBox(height: 4),
      Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(Icons.remove, onMinus),
          SizedBox(
            width: 64,
            child: Text(
              value,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
            ),
          ),
          _btn(Icons.add, onPlus),
        ],
      ),
    ],
  );

  Widget _btn(IconData i, VoidCallback f) => IconButton.filledTonal(
    onPressed: () {
      HapticFeedback.lightImpact();
      f();
    },
    icon: Icon(i, size: 18),
    style: IconButton.styleFrom(backgroundColor: RC.surface2),
  );
}

void toast(BuildContext context, String msg) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(msg)));
}

String fmtDuration(int seconds) {
  final m = seconds ~/ 60, s = seconds % 60;
  return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
}
