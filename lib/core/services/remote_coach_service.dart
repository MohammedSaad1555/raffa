import 'package:cloud_functions/cloud_functions.dart';

/// Pro: weekly AI review produced server-side (Cloud Function → LLM).
/// The client never holds an LLM key. Output is advisory and validated by [CoachGuardrails].
class CoachReview {
  final String headline;
  final List<String> insights;
  final List<({String exerciseId, String replacementId, String reason})> swaps;
  final DateTime createdAt;
  const CoachReview({required this.headline, required this.insights, required this.swaps, required this.createdAt});

  Map<String, dynamic> toJson() => {
    'headline': headline,
    'insights': insights,
    'swaps': [
      for (final s in swaps) {'exerciseId': s.exerciseId, 'replacementId': s.replacementId, 'reason': s.reason},
    ],
    'createdAt': createdAt.toIso8601String(),
  };

  factory CoachReview.fromJson(Map<String, dynamic> j) => CoachReview(
    headline: j['headline'] as String? ?? '',
    insights: [for (final i in (j['insights'] as List? ?? const [])) '$i'],
    swaps: [
      for (final s in (j['swaps'] as List? ?? const []))
        (exerciseId: '${(s as Map)['exerciseId']}', replacementId: '${s['replacementId']}', reason: '${s['reason'] ?? ''}'),
    ],
    createdAt: DateTime.tryParse(j['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class RemoteCoachService {
  final bool available;
  RemoteCoachService({required this.available});

  Future<CoachReview> weeklyReview(Map<String, dynamic> summary) async {
    if (!available) throw StateError('backend not configured');
    final res = await FirebaseFunctions.instance
        .httpsCallable('weeklyCoachReview', options: HttpsCallableOptions(timeout: const Duration(seconds: 45)))
        .call(summary);
    return CoachReview.fromJson({...Map<String, dynamic>.from(res.data as Map), 'createdAt': DateTime.now().toIso8601String()});
  }
}

/// Pro: meal estimate from a photo or a short description (Cloud Function → vision LLM).
/// Always an estimate: the UI shows it for the user to edit before saving.
class MealEstimate {
  final String name;
  final int kcal;
  final double protein;
  final double carbs;
  final double fat;
  const MealEstimate({required this.name, required this.kcal, required this.protein, required this.carbs, required this.fat});

  factory MealEstimate.fromJson(Map<String, dynamic> j) => MealEstimate(
    name: '${j['name'] ?? 'وجبة'}',
    kcal: (j['kcal'] as num).round(),
    protein: (j['protein'] as num).toDouble(),
    carbs: (j['carbs'] as num).toDouble(),
    fat: (j['fat'] as num).toDouble(),
  );
}

extension MealEstimateCall on RemoteCoachService {
  Future<MealEstimate> estimateMeal({String? text, String? imageBase64, String mediaType = 'image/jpeg'}) async {
    if (!available) throw StateError('backend not configured');
    final res = await FirebaseFunctions.instance
        .httpsCallable('estimateMeal', options: HttpsCallableOptions(timeout: const Duration(seconds: 40)))
        .call({'text': text, 'image': imageBase64, 'mediaType': mediaType});
    return MealEstimate.fromJson(Map<String, dynamic>.from(res.data as Map));
  }
}
