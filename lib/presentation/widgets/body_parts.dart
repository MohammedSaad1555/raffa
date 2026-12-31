import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/enums.dart';

/// Short list of the muscle groups a session trains, shown on the home card.
String sessionMuscles(SessionType t) => switch (t) {
  SessionType.fullBodyA => 'الصدر · الأرجل · الظهر',
  SessionType.fullBodyB => 'الظهر · الأكتاف · الأرجل',
  SessionType.fullBodyC => 'الأرجل · الصدر · الذراعين',
  SessionType.upper => 'الصدر · الظهر · الأكتاف',
  SessionType.push => 'الصدر · الأكتاف · الترايسبس',
  SessionType.pull => 'الظهر · البايسبس',
  SessionType.lower || SessionType.legs => 'الأرجل · الأرداف',
  SessionType.custom => '',
};

/// Energy picked on the home screen (0 low, 1 normal, 2 high); pre-fills the workout check-in.
final homeEnergyProvider = StateProvider<int?>((_) => null);
