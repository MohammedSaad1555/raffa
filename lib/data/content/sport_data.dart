import '../../domain/entities/enums.dart';

/// Ready-made sports for the setup picker. MET values follow the Compendium of Physical
/// Activities (recreational play), rounded. Users can still add their own sport.
class SportPreset {
  final String name;
  final Set<BodyArea> areas;
  final double met;
  final bool light;
  const SportPreset(this.name, this.areas, this.met, {this.light = false});
}

const _legs = BodyArea.legs, _sh = BodyArea.shoulders, _arms = BodyArea.arms, _back = BodyArea.back, _core = BodyArea.core;

const kSports = <SportPreset>[
  SportPreset('كرة القدم', {_legs}, 7),
  SportPreset('الجري', {_legs}, 8),
  SportPreset('البادل', {_legs, _sh, _arms}, 6),
  SportPreset('كرة السلة', {_legs, _sh, _arms}, 6.5),
  SportPreset('التنس', {_legs, _sh, _arms}, 7),
  SportPreset('الإسكواش', {_legs, _sh, _arms}, 9),
  SportPreset('كرة الطائرة', {_legs, _sh, _arms}, 4),
  SportPreset('كرة اليد', {_legs, _sh, _arms}, 8),
  SportPreset('ركوب الدراجة', {_legs}, 7),
  SportPreset('الهايكنج وصعود الجبال', {_legs}, 6),
  SportPreset('السباحة', {_back, _sh, _arms}, 7),
  SportPreset('التسلق', {_back, _sh, _arms}, 7),
  SportPreset('التجديف أو الكاياك', {_back, _sh, _arms}, 6),
  SportPreset('الملاكمة', {_sh, _arms, _core}, 8),
  SportPreset('الفنون القتالية', {_legs, _sh, _arms, _core}, 8),
  SportPreset('كروس فت', {_legs, _back, _sh, _arms, _core}, 8),
  SportPreset('ركوب الخيل', {_legs, _core}, 5),
  SportPreset('يوغا أو بيلاتس', {_core}, 3, light: true),
];

/// Intensity assumed for a sport the user types in.
const kCustomSportMet = 6.0;

SportPreset? presetNamed(String name) {
  for (final s in kSports) {
    if (s.name == name) return s;
  }
  return null;
}
