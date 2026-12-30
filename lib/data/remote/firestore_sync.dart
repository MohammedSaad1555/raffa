import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import '../../domain/repositories/repositories.dart';

/// Firestore layout: users/{uid}/{data|sessions|meals|daily}/{id}
/// Firestore's offline persistence queues writes while offline.
class FirestoreSync implements RemoteSync {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>>? get _user {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return uid == null ? null : _db.collection('users').doc(uid);
  }

  @override
  Future<void> put(String collection, String id, Map<String, dynamic> data) async {
    try {
      await _user?.collection(collection).doc(id).set({...data, 'updatedAt': FieldValue.serverTimestamp()}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('sync put failed: $e');
    }
  }

  @override
  Future<void> delete(String collection, String id) async {
    try {
      await _user?.collection(collection).doc(id).delete();
    } catch (e) {
      debugPrint('sync delete failed: $e');
    }
  }

  @override
  Future<Map<String, dynamic>?> pullAll() async {
    final u = _user;
    if (u == null) return null;
    Map<String, dynamic> clean(Map<String, dynamic> m) => Map.of(m)..remove('updatedAt');
    // Server only: an offline cache can look empty and would wrongly send the user to setup.
    const server = GetOptions(source: Source.server);
    final data = await u.collection('data').get(server);
    if (data.docs.isEmpty) return null;
    final byId = {for (final d in data.docs) d.id: clean(d.data())};
    final sessions = await u.collection('sessions').get(server);
    final meals = await u.collection('meals').get(server);
    final daily = await u.collection('daily').get(server);
    return {
      'profile': byId['profile'],
      'plan': byId['plan'],
      'states': byId['states'],
      'sessions': [for (final d in sessions.docs) clean(d.data())],
      'meals': [for (final d in meals.docs) clean(d.data())],
      'daily': {for (final d in daily.docs) d.id: clean(d.data())},
    };
  }
}

class NoopSync implements RemoteSync {
  @override
  Future<void> put(String collection, String id, Map<String, dynamic> data) async {}
  @override
  Future<void> delete(String collection, String id) async {}
  @override
  Future<Map<String, dynamic>?> pullAll() async => null;
}
