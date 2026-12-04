import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../utils/streak_util.dart';
import 'performance_monitor.dart';

class VoteService {
  final _rtdb = FirebaseDatabase.instance.ref();
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<void> castVoteAndPrediction({
    required String todayDate, // '2026-12-03'
    required String choice, // 'A' veya 'B'
    required int predictedA,
  }) async {
    final l10n = AppLocalizations.current();
    final user = _auth.currentUser;
    if (user == null) throw Exception(l10n.errNotSignedIn);

    final userVoteDoc = _firestore
        .collection('user_history')
        .doc(user.uid)
        .collection('votes')
        .doc(todayDate);

    // 1. İstemci taraflı çift oy engelleme kontrolü (Firestore cache/server)
    final existingVote =
        await userVoteDoc.get(const GetOptions(source: Source.serverAndCache));
    if (existingVote.exists) {
      throw Exception(l10n.errAlreadyVoted);
    }

    // 2. RTDB üzerinde atomic artırma (Sayacı 1 artır)
    final dailyRef = _rtdb.child('daily_counts/$todayDate');
    final choiceKey = choice == 'A' ? 'count_a' : 'count_b';

    await dailyRef.update({
      choiceKey: ServerValue.increment(1),
      'total': ServerValue.increment(1),
    });

    // 3. Kullanıcının kendi tercihini Firestore'a kaydet (1 yazma maliyeti)
    await userVoteDoc.set({
      'choice': choice,
      'predicted_percentage_a': predictedA,
      'created_at': FieldValue.serverTimestamp(),
    });

    // 4. Kullanıcı profilindeki streak sayacını güncelle (1 yazma)
    // Dün oy verdiyse seri artar; aradan gün geçtiyse 1'den başlar.
    final userRef = _firestore.collection('users').doc(user.uid);
    final userData = (await userRef.get()).data();
    await userRef.set({
      'last_vote_date': todayDate,
      'streak': StreakUtil.nextStreak(
        (userData?['streak'] as num?)?.toInt() ?? 0,
        userData?['last_vote_date'] as String?,
        todayDate,
      ),
    }, SetOptions(merge: true));

    // 5. Aktif bir lobideyse lobi üye kaydını anlık güncelle (best-effort)
    try {
      final prefs = await SharedPreferences.getInstance();
      final lobbyCode = prefs.getString('lobby_code');
      if (lobbyCode != null && lobbyCode.isNotEmpty) {
        final playerName = prefs.getString('player_name') ?? l10n.unnamedMember;
        final lobbyRef = _firestore.collection('lobbies').doc(lobbyCode);
        final snap = await lobbyRef.get();
        if (snap.exists) {
          final members =
              (snap.data()?['members'] as Map<String, dynamic>?) ?? {};
          final existing = members[user.uid] as Map<String, dynamic>?;
          if (existing != null) {
            await lobbyRef.update({
              'members.${user.uid}': {
                ...existing,
                'name': existing['name'] ?? playerName,
                'last_choice': choice,
                'last_vote_date': todayDate,
              },
            });
          }
        }
      }
    } catch (e, st) {
      await PerformanceMonitor.recordNonFatal(
        e,
        st,
        reason: 'Lobby vote sync warning',
      );
    }

    PerformanceMonitor.breadcrumb('vote_cast:$choice:$predictedA');
  }
}
