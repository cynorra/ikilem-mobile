import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'analytics_service.dart';
import 'performance_monitor.dart';

class LobbyNotFoundException implements Exception {
  const LobbyNotFoundException();
}

class LobbyService {
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  // 6 Haneli Rastgele Kod Üretici
  String _generateLobbyCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final random = Random();
    return List.generate(
      6,
      (index) => chars[random.nextInt(chars.length)],
    ).join();
  }

  // Yeni Lobi Kur
  Future<String> createLobby(String lobbyName, String userName) async {
    final uid = _auth.currentUser!.uid;
    final code = _generateLobbyCode();

    await _firestore.collection('lobbies').doc(code).set({
      'name': lobbyName,
      'code': code,
      'created_by': uid,
      'created_at': FieldValue.serverTimestamp(),
      'members': {
        uid: {
          'name': userName,
          'role': 'admin',
          'last_choice': null,
          'last_vote_date': null,
        },
      },
    });

    // Kullanıcının kendi dokümanına lobi referansını ekle
    await _firestore.collection('users').doc(uid).set({
      'current_lobby_code': code,
    }, SetOptions(merge: true));

    await AnalyticsService.logLobbyAction('created');
    PerformanceMonitor.breadcrumb('lobby_created:$code');
    return code;
  }

  // Koda Göre Lobiye Katıl
  Future<void> joinLobby(String code, String userName) async {
    final uid = _auth.currentUser!.uid;
    final normalizedCode = code.trim().toUpperCase();
    final docRef = _firestore.collection('lobbies').doc(normalizedCode);

    final docSnap = await docRef.get();
    if (!docSnap.exists) {
      throw const LobbyNotFoundException();
    }

    await docRef.update({
      'members.$uid': {
        'name': userName,
        'role': 'member',
        'last_choice': null,
        'last_vote_date': null,
      },
    });

    await _firestore.collection('users').doc(uid).set({
      'current_lobby_code': normalizedCode,
    }, SetOptions(merge: true));

    await AnalyticsService.logLobbyAction('joined');
    PerformanceMonitor.breadcrumb('lobby_joined:$normalizedCode');
  }

  // Lobiden ayrıl: üyeliği sil ve kullanıcı dokümanındaki referansı temizle
  Future<void> leaveLobby(String code) async {
    final uid = _auth.currentUser!.uid;
    await _firestore.collection('lobbies').doc(code).update({
      'members.$uid': FieldValue.delete(),
    });
    await _firestore.collection('users').doc(uid).set({
      'current_lobby_code': FieldValue.delete(),
    }, SetOptions(merge: true));
    await AnalyticsService.logLobbyAction('left');
    PerformanceMonitor.breadcrumb('lobby_left:$code');
  }
}
