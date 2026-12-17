import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/server_time_util.dart';
import '../utils/week_util.dart';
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

  Future<String> _ensureUid() async {
    final existing = _auth.currentUser?.uid;
    if (existing != null) return existing;
    final cred = await _auth.signInAnonymously();
    final uid = cred.user?.uid;
    if (uid == null) throw StateError('Auth session unavailable');
    return uid;
  }

  // Yeni Lobi Kur
  Future<String> createLobby(String lobbyName, String userName) async {
    final uid = await _ensureUid();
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
    final uid = await _ensureUid();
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
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    await _firestore.collection('lobbies').doc(code).update({
      'members.$uid': FieldValue.delete(),
    });
    await _firestore.collection('users').doc(uid).set({
      'current_lobby_code': FieldValue.delete(),
    }, SetOptions(merge: true));
    await AnalyticsService.logLobbyAction('left');
    PerformanceMonitor.breadcrumb('lobby_left:$code');
  }

  /// Puanlama sonrası lobi üye kaydına toplam ve haftalık puanı yazar.
  /// Haftalık puan, oy tarihinin haftası değişince sıfırdan başlar.
  Future<void> syncScore({
    required int totalScore,
    required int earned,
    required String voteDate,
  }) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return;
    final prefs = await SharedPreferences.getInstance();
    final code = prefs.getString('lobby_code');
    if (code == null || code.isEmpty) return;

    final ref = _firestore.collection('lobbies').doc(code);
    final snap = await ref.get();
    final existing =
        (snap.data()?['members'] as Map<String, dynamic>?)?[uid]
            as Map<String, dynamic>?;
    if (existing == null) return;

    final week = WeekUtil.weekId(voteDate);
    final sameWeek = existing['week_id'] == week;
    final weekScore =
        (sameWeek ? (existing['week_score'] as num?)?.toInt() ?? 0 : 0) +
            earned;
    await ref.update({
      'members.$uid': {
        ...existing,
        'score': totalScore,
        'week_id': week,
        'week_score': weekScore,
      },
    });
  }
}
