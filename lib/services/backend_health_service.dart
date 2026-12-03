import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';

import 'lobby_service.dart';

/// Firebase backend uçtan uca sağlık testi (Auth, Firestore, RTDB, Lobi).
class BackendHealthService {
  static Future<Map<String, String>> runSelfTest(String todayDate) async {
    final results = <String, String>{};

    if (Firebase.apps.isEmpty) {
      results['firebase'] = 'FAIL: Firebase not initialized';
      debugPrint('[BACKEND_TEST] $results');
      return results;
    }

    // 1. Firebase Auth (Anonymous)
    try {
      var user = FirebaseAuth.instance.currentUser;
      user ??= (await FirebaseAuth.instance.signInAnonymously()).user;
      results['auth'] = user != null ? 'PASS (${user.uid.substring(0, 6)})' : 'FAIL';
    } catch (e) {
      results['auth'] = 'FAIL: $e';
    }

    // 2. Firestore Questions Read
    try {
      final snap = await FirebaseFirestore.instance
          .collection('questions')
          .doc(todayDate)
          .get();
      results['firestore_question_read'] =
          snap.exists ? 'PASS (today doc)' : 'PASS (no today doc, reachable)';
    } catch (e) {
      results['firestore_question_read'] = 'FAIL: $e';
    }

    // 3. Firestore User Profile Write + Readback
    try {
      final uid = FirebaseAuth.instance.currentUser?.uid;
      if (uid != null) {
        final ref = FirebaseFirestore.instance.collection('users').doc(uid);
        await ref.set(
          {'last_health_check': FieldValue.serverTimestamp()},
          SetOptions(merge: true),
        );
        final doc = await ref.get();
        results['firestore_user_rw'] = doc.exists ? 'PASS' : 'FAIL';
      } else {
        results['firestore_user_rw'] = 'SKIP (no uid)';
      }
    } catch (e) {
      results['firestore_user_rw'] = 'FAIL: $e';
    }

    // 4. Realtime Database Read
    try {
      final snap = await FirebaseDatabase.instance
          .ref('daily_counts/$todayDate')
          .get();
      results['rtdb_counts_read'] =
          'PASS (exists=${snap.exists})';
    } catch (e) {
      results['rtdb_counts_read'] = 'FAIL: $e';
    }

    // 5. Lobby Create -> Read -> Leave -> Delete lifecycle
    try {
      final lobbyService = LobbyService();
      final code = await lobbyService.createLobby('HealthCheck', 'Tester');
      final doc = await FirebaseFirestore.instance
          .collection('lobbies')
          .doc(code)
          .get();
      await lobbyService.leaveLobby(code);
      await FirebaseFirestore.instance.collection('lobbies').doc(code).delete();
      results['firestore_lobby_lifecycle'] = doc.exists ? 'PASS ($code)' : 'FAIL';
    } catch (e) {
      results['firestore_lobby_lifecycle'] = 'FAIL: $e';
    }

    debugPrint('[BACKEND_TEST] SUMMARY: $results');
    return results;
  }
}
