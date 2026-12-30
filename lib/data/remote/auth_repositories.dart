import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/repositories.dart';
import '../local/local_store.dart';

class AuthFailure implements Exception {
  final String message;
  const AuthFailure(this.message);
  @override
  String toString() => message;
}

class FirebaseAuthRepository implements AuthRepository {
  final FirebaseAuth _auth = FirebaseAuth.instance;

  AppUser? _map(User? u) => u == null ? null : AppUser(uid: u.uid, email: u.email, name: u.displayName);

  @override
  Stream<AppUser?> changes() => _auth.authStateChanges().map(_map);

  @override
  AppUser? get current => _map(_auth.currentUser);

  @override
  Future<AppUser> signIn(String email, String password) => _guard(() async {
    final c = await _auth.signInWithEmailAndPassword(email: email.trim(), password: password);
    return _map(c.user)!;
  });

  @override
  Future<AppUser> signUp(String name, String email, String password) => _guard(() async {
    final c = await _auth.createUserWithEmailAndPassword(email: email.trim(), password: password);
    await c.user!.updateDisplayName(name.trim());
    return AppUser(uid: c.user!.uid, email: c.user!.email, name: name.trim());
  });

  @override
  Future<void> resetPassword(String email) => _guard(() => _auth.sendPasswordResetEmail(email: email.trim()));

  @override
  Future<void> signOut() => _auth.signOut();

  @override
  Future<void> deleteAccount() => _guard(() async => _auth.currentUser?.delete());

  Future<T> _guard<T>(Future<T> Function() f) async {
    try {
      return await f();
    } on FirebaseAuthException catch (e) {
      throw AuthFailure(switch (e.code) {
        'invalid-email' => 'البريد الإلكتروني غير صحيح.',
        'user-not-found' || 'wrong-password' || 'invalid-credential' => 'البريد أو كلمة المرور غير صحيحة.',
        'email-already-in-use' => 'هذا البريد مسجل مسبقًا. سجّل الدخول بدلًا من ذلك.',
        'weak-password' => 'كلمة المرور ضعيفة. استخدم 8 أحرف على الأقل.',
        'too-many-requests' => 'محاولات كثيرة. حاول بعد قليل.',
        'network-request-failed' => 'لا يوجد اتصال بالإنترنت.',
        'requires-recent-login' => 'لأمان حسابك، سجّل الخروج ثم الدخول مجددًا قبل الحذف.',
        _ => 'تعذر إكمال العملية. حاول مرة أخرى.',
      });
    }
  }
}

/// Development-only auth used when Firebase isn't configured yet. Never ship to production
/// (bootstrap refuses it in release builds). Data stays on the device.
class LocalAuthRepository implements AuthRepository {
  final LocalStore store;
  final _ctrl = StreamController<AppUser?>.broadcast();
  LocalAuthRepository(this.store);

  @override
  AppUser? get current {
    final m = store.getMap(Keys.localUser);
    return m == null ? null : AppUser(uid: m['uid'] as String, email: m['email'] as String?, name: m['name'] as String?, isLocalOnly: true);
  }

  @override
  Stream<AppUser?> changes() async* {
    yield current;
    yield* _ctrl.stream;
  }

  Future<AppUser> _set(String? name, String email) async {
    final u = {'uid': const Uuid().v4(), 'email': email.trim(), 'name': name};
    await store.putMap(Keys.localUser, u);
    final user = current!;
    _ctrl.add(user);
    return user;
  }

  @override
  Future<AppUser> signIn(String email, String password) => _set(null, email);
  @override
  Future<AppUser> signUp(String name, String email, String password) => _set(name, email);
  @override
  Future<void> resetPassword(String email) async {}
  @override
  Future<void> signOut() async {
    await store.remove(Keys.localUser);
    _ctrl.add(null);
  }

  @override
  Future<void> deleteAccount() => signOut();
}
