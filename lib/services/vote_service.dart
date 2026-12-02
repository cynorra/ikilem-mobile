import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class VoteService {
  final _rtdb = FirebaseDatabase.instance.ref();
  final _firestore = FirebaseFirestore.instance;
  final _auth = FirebaseAuth.instance;

  Future<void> castVoteAndPrediction({
    required String todayDate, // '2026-12-01'
    required String choice, // 'A' veya 'B'
    required int predictedA,
  }) async {
    final user = _auth.currentUser;
    if (user == null) throw Exception('Oturum açık değil');

    final userVoteDoc = _firestore
        .collection('user_history')
        .doc(user.uid)
        .collection('votes')
        .doc(todayDate);

    // 1. İstemci taraflı çift oy engelleme kontrolü (Firestore cache/server)
    final existingVote =
        await userVoteDoc.get(const GetOptions(source: Source.serverAndCache));
    if (existingVote.exists) {
      throw Exception('Bugün zaten oy kullandınız.');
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
    await _firestore.collection('users').doc(user.uid).set({
      'last_vote_date': todayDate,
      'streak': FieldValue.increment(1),
    }, SetOptions(merge: true));
  }
}
