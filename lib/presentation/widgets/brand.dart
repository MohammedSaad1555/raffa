import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../app/theme.dart';

/// The "R" monogram, drawn in code so it stays crisp at any size.
class RaffaLogo extends StatelessWidget {
  final double size;
  final bool glow;
  const RaffaLogo({super.key, this.size = 64, this.glow = true});
  @override
  Widget build(BuildContext context) => Container(
    decoration: glow ? BoxDecoration(boxShadow: RC.glow(.45, size * .6)) : null,
    child: CustomPaint(size: Size.square(size), painter: _LogoPainter()),
  );
}

class _LogoPainter extends CustomPainter {
  @override
  void paint(Canvas c, Size s) {
    final k = s.width / 64;
    final p = Paint()
      ..color = RC.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.5 * k
      ..strokeCap = StrokeCap.square
      ..strokeJoin = StrokeJoin.miter;
    final path = Path()
      ..moveTo(18 * k, 55 * k)
      ..lineTo(18 * k, 11 * k)
      ..lineTo(34 * k, 11 * k)
      ..arcToPoint(Offset(34 * k, 34 * k), radius: Radius.circular(11.5 * k))
      ..lineTo(23 * k, 34 * k)
      ..moveTo(32 * k, 34 * k)
      ..lineTo(45 * k, 55 * k);
    c.drawPath(path, p);
    c.drawLine(Offset(44 * k, 7 * k), Offset(52 * k, 3 * k), p..strokeWidth = 4 * k..strokeCap = StrokeCap.round);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

/// Logo + Arabic wordmark + latin "RAFFA'".
class RaffaWordmark extends StatelessWidget {
  final double logo;
  final double title;
  const RaffaWordmark({super.key, this.logo = 64, this.title = 34});
  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      RaffaLogo(size: logo),
      SizedBox(height: logo * .2),
      Text('رفّاع', style: TextStyle(fontSize: title, fontWeight: FontWeight.w700, height: 1.1)),
      const SizedBox(height: 4),
      Text(
        "RAFFA'",
        textDirection: TextDirection.ltr,
        style: TextStyle(fontSize: title * .32, letterSpacing: title * .2, color: RC.dim),
      ),
    ],
  );
}

/// Soft lime halo behind hero content.
class GlowBackdrop extends StatelessWidget {
  final Widget child;
  final Alignment center;
  final double radius;
  const GlowBackdrop({super.key, required this.child, this.center = const Alignment(0, -.2), this.radius = .9});
  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      gradient: RadialGradient(
        center: center,
        radius: radius,
        colors: [RC.green.withOpacity(.18), RC.bg.withOpacity(0)],
      ),
    ),
    child: child,
  );
}

/// Icon inside a glowing circle (onboarding, empty states).
class GlowIcon extends StatelessWidget {
  final IconData icon;
  final double size;
  const GlowIcon(this.icon, {super.key, this.size = 132});
  @override
  Widget build(BuildContext context) => Container(
    width: size * 1.8,
    height: size * 1.8,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: RadialGradient(colors: [RC.green.withOpacity(.26), RC.green.withOpacity(0)]),
    ),
    child: Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFF0C130A),
        border: Border.all(color: RC.greenEdge, width: 1.5),
        boxShadow: RC.glow(.3, 46),
      ),
      child: Icon(icon, size: size * .46, color: RC.green),
    ),
  );
}

/// Rounded square that holds an icon in lists and tiles.
class IconBox extends StatelessWidget {
  final IconData icon;
  final bool active;
  final double size;
  final Color? color;
  const IconBox(this.icon, {super.key, this.active = false, this.size = 42, this.color});
  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: active ? const Color(0xFF1A2A10) : RC.surface2, borderRadius: BorderRadius.circular(size * .31)),
    child: Icon(icon, size: size * .5, color: color ?? (active ? RC.green : RC.soft)),
  );
}

/// Single-choice row: icon, title + subtitle, radio check (goal, level, place, plan).
class OptionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;
  const OptionTile({super.key, required this.icon, required this.title, this.subtitle, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: selected ? RC.greenTint : RC.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: selected ? RC.green : RC.line, width: selected ? 1.5 : 1),
          boxShadow: selected ? RC.glow(.12, 18) : null,
        ),
        child: Row(
          children: [
            IconBox(icon, active: selected),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
                  if (subtitle != null) Text(subtitle!, style: const TextStyle(fontSize: 12, color: RC.dim)),
                ],
              ),
            ),
            RadioDot(selected),
          ],
        ),
      ),
    ),
  );
}

class RadioDot extends StatelessWidget {
  final bool on;
  const RadioDot(this.on, {super.key});
  @override
  Widget build(BuildContext context) => AnimatedContainer(
    duration: const Duration(milliseconds: 160),
    width: 22,
    height: 22,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      color: on ? RC.green : Colors.transparent,
      border: on ? null : Border.all(color: const Color(0xFF3A443B), width: 2),
    ),
    child: on ? const Icon(Icons.check, size: 14, color: RC.onGreen) : null,
  );
}

/// Square grid tile with an icon and a check badge (equipment).
class GridOption extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  const GridOption({super.key, required this.icon, required this.label, required this.selected, required this.onTap});
  @override
  Widget build(BuildContext context) => GestureDetector(
    onTap: () {
      HapticFeedback.selectionClick();
      onTap();
    },
    child: AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: selected ? RC.greenTint : RC.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: selected ? RC.green : RC.line, width: selected ? 1.5 : 1),
      ),
      child: Stack(
        children: [
          Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(icon, size: 30, color: selected ? RC.green : RC.soft),
                const SizedBox(height: 8),
                Text(label, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
              ],
            ),
          ),
          if (selected)
            const PositionedDirectional(
              top: 8,
              end: 8,
              child: CircleAvatar(radius: 9, backgroundColor: RC.green, child: Icon(Icons.check, size: 12, color: RC.onGreen)),
            ),
        ],
      ),
    ),
  );
}

/// Numbered progress stepper: 1 — 2 — 3 — 4.
class PhaseStepper extends StatelessWidget {
  final int count;
  final int current;
  const PhaseStepper({super.key, required this.count, required this.current});
  @override
  Widget build(BuildContext context) => Row(
    children: [
      for (var i = 0; i < count; i++) ...[
        AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          width: 30,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: i <= current ? RC.green : Colors.transparent,
            border: i <= current ? null : Border.all(color: const Color(0xFF2E382E), width: 1.5),
            boxShadow: i == current ? RC.glow(.55, 18) : null,
          ),
          child: Text(
            '${i + 1}',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13, color: i <= current ? RC.onGreen : const Color(0xFF6F7A6E)),
          ),
        ),
        if (i < count - 1)
          Expanded(
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 6),
              color: i < current ? RC.green : const Color(0xFF232B24),
            ),
          ),
      ],
    ],
  );
}

/// Small metric box (weight / rest / reps, age / height / weight).
class StatBox extends StatelessWidget {
  final String label;
  final String value;
  final String? unit;
  final Widget? footer;
  const StatBox({super.key, required this.label, required this.value, this.unit, this.footer});
  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
    decoration: BoxDecoration(color: RC.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: RC.line)),
    child: Column(
      children: [
        Text(label, style: const TextStyle(fontSize: 12, color: RC.dim)),
        const SizedBox(height: 2),
        Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700)),
        if (unit != null) Text(unit!, style: const TextStyle(fontSize: 12, color: RC.dim)),
        if (footer != null) ...[const SizedBox(height: 6), footer!],
      ],
    ),
  );
}

/// Centered title bar used by pushed screens (back on the right in RTL).
class TitleBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final Widget? trailing;
  final VoidCallback? onBack;
  const TitleBar(this.title, {super.key, this.trailing, this.onBack});
  @override
  Size get preferredSize => const Size.fromHeight(64);
  @override
  Widget build(BuildContext context) => SafeArea(
    bottom: false,
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
          SquareButton(Icons.arrow_back_ios_new, label: 'رجوع', onTap: onBack ?? () => Navigator.of(context).maybePop()),
          Expanded(child: Text(title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700))),
          trailing ?? const SizedBox(width: 44),
        ],
      ),
    ),
  );
}

class SquareButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  const SquareButton(this.icon, {super.key, required this.label, this.onTap});
  @override
  Widget build(BuildContext context) => Semantics(
    button: true,
    label: label,
    child: Material(
      color: RC.surface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14), side: const BorderSide(color: RC.line)),
      child: InkWell(
        customBorder: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onTap: onTap,
        child: SizedBox(width: 44, height: 44, child: Icon(icon, size: 18, color: RC.text)),
      ),
    ),
  );
}
