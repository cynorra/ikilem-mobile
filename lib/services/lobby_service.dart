import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/server_time_util.dart';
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

  // Bugün daha önce oy verildiyse yeni/katılınan lobiye anında yansıt
  Future<({String? choice, String? voteDate})> _todayVoteIfAny() async {
    try {
      final today = ServerTimeUtil.getTodayDateString();
      final prefs = await SharedPreferences.getInstance();
      final choice = prefs.getString('voted_$today');
      if (choice != null && choice.isNotEmpty) {
        return (choice: choice, voteDate: today);
      }
    } catch (_) {
      // Yerel önbellek okunamazsa boş başlat.
    }
    return (choice: null, voteDate: null);
  }

  // Yeni Lobi Kur
  Future<String> createLobby(String lobbyName, String userName) async {
    final uid = _auth.currentUser!.uid;
    final code = _generateLobbyCode();
    final todayVote = await _todayVoteIfAny();

    await _firestore.collection('lobbies').doc(code).set({
      'name': lobbyName,
      'code': code,
      'created_by': uid,
      'created_at': FieldValue.serverTimestamp(),
      'members': {
        uid: {
          'name': userName,
          'role': 'admin',
          'last_choice': todayVote.choice,
          'last_vote_date': todayVote.voteDate,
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

    final todayVote = await _todayVoteIfAny();
    await docRef.update({
      'members.$uid': {
        'name': userName,
        'role': 'member',
        'last_choice': todayVote.choice,
        'last_vote_date': todayVote.voteDate,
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
