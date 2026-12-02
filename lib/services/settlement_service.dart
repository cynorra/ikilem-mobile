import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';

class SettlementService {
  final _firestore = FirebaseFirestore.instance;
  final _rtdb = FirebaseDatabase.instance.ref();
  final _auth = FirebaseAuth.instance;

  /// Kullanıcı uygulamayı her açtığında arka planda sessizce tetiklenir
  Future<Map<String, dynamic>?> checkAndSettleYesterday(
    String yesterdayDate,
  ) async {
    final uid = _auth.currentUser?.uid;
    if (uid == null) return null;

    final voteDocRef = _firestore
        .collection('user_history')
        .doc(uid)
        .collection('votes')
        .doc(yesterdayDate);

    final voteSnapshot = await voteDocRef.get();
    if (!voteSnapshot.exists) return null;

    final voteData = voteSnapshot.data()!;
    // Eğer dün zaten puanlandıysa tekrar hesaplama
    if (voteData.containsKey('settled') && voteData['settled'] == true) {
      return null;
    }

    // 1. RTDB'den dünün kesinleşen kitle sayılarını tek seferlik çek
    final rtdbSnapshot =
        await _rtdb.child('daily_counts/$yesterdayDate').get();
    if (!rtdbSnapshot.exists || rtdbSnapshot.value == null) return null;

    final counts = Map<String, dynamic>.from(rtdbSnapshot.value as Map);
    final countA = (counts['count_a'] as num?)?.toInt() ?? 0;
    final total = (counts['total'] as num?)?.toInt() ?? 0;

    if (total == 0) return null;

    final finalPercentA = ((countA / total) * 100).round();
    final predictedA =
        (voteData['predicted_percentage_a'] as num?)?.toInt() ?? 50;

    // 2. Sapma ve Puan Hesabı: Max 100, her %1 sapma 2 puan düşürür
    final delta = (predictedA - finalPercentA).abs();
    final earnedScore = (100 - (delta * 2)).clamp(0, 100);

    // 3. Firestore'a sonucu yaz ve profil puanına ekle (Batch write ile 1 istek)
    final batch = _firestore.batch();
    batch.update(voteDocRef, {
      'settled': true,
      'final_percent_a': finalPercentA,
      'earned_score': earnedScore,
      'delta': delta,
    });

    final userRef = _firestore.collection('users').doc(uid);
    batch.set(
      userRef,
      {'total_score': FieldValue.increment(earnedScore)},
      SetOptions(merge: true),
    );

    await batch.commit();

    return {
      'yesterday_date': yesterdayDate,
      'earned_score': earnedScore,
      'final_percent_a': finalPercentA,
      'predicted_a': predictedA,
      'delta': delta,
    };
  }
}
