import 'dart:math';

double roundTo(double v, double step, {double min = 0}) {
  if (step <= 0) return v;
  final r = (v / step).round() * step;
  return max(min, double.parse(r.toStringAsFixed(2)));
}

/// Epley estimated 1RM.
double epley(double weight, int reps) => reps <= 0 || weight <= 0 ? 0 : weight * (1 + reps / 30);

String fmtKg(double? kg) {
  if (kg == null) return '—';
  return kg == kg.roundToDouble() ? kg.toStringAsFixed(0) : kg.toStringAsFixed(1);
}
