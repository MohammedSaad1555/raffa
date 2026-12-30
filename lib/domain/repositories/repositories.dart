import '../entities/nutrition.dart';
import '../entities/plan.dart';
import '../entities/session_log.dart';
import '../entities/user_profile.dart';

class AppUser {
  final String uid;
  final String? email;
  final String? name;
  final bool isLocalOnly;
  const AppUser({required this.uid, this.email, this.name, this.isLocalOnly = false});
}

abstract interface class AuthRepository {
  Stream<AppUser?> changes();
  AppUser? get current;
  Future<AppUser> signIn(String email, String password);
  Future<AppUser> signUp(String name, String email, String password);
  Future<void> resetPassword(String email);
  Future<void> signOut();
  Future<void> deleteAccount();
}

/// Single source of truth on device; every write is mirrored to the cloud by [RemoteSync].
abstract interface class TrainingRepository {
  UserProfile? loadProfile();
  Future<void> saveProfile(UserProfile p);
  WeeklyPlan? loadPlan();
  Future<void> savePlan(WeeklyPlan p);
  Map<String, ExerciseState> loadStates();
  Future<void> saveStates(Map<String, ExerciseState> s);
  List<SessionLog> loadSessions();
  Future<void> addSession(SessionLog s);
  Future<void> clearAll();
}

abstract interface class HealthRepository {
  List<MealEntry> loadMeals();
  Future<void> addMeal(MealEntry m);
  Future<void> deleteMeal(String id);
  Map<String, int> loadWater();
  Future<void> setWater(String day, int ml);
  Map<String, double> loadBodyWeight();
  Future<void> setBodyWeight(String day, double kg);
}

abstract interface class RemoteSync {
  Future<void> put(String collection, String id, Map<String, dynamic> data);
  Future<void> delete(String collection, String id);

  /// Downloads the user's cloud data (new device / reinstall). Returns null when nothing exists.
  Future<Map<String, dynamic>?> pullAll();
}
