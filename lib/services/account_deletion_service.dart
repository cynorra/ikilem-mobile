import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'performance_monitor.dart';

/// Kullanıcının tüm uzak ve yerel verisini siler (Play "hesap silme" gereksinimi).
class AccountDeletionService {
  /// Başarısızlıkta istisna fırlatır; çağıran taraf kullanıcıya hata gösterir.
  static Future<void> deleteEntireUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final uid = user.uid;
    final firestore = FirebaseFirestore.instance;
    final prefs = await SharedPreferences.getInstance();

    // 1. Lobi üyeliği: üyeliği kaldır; kurucuysa ve tek üyeyse lobiyi sil (best-effort)
    try {
      final userDoc = await firestore.collection('users').doc(uid).get();
      final code = (userDoc.data()?['current_lobby_code'] as String?) ??
          prefs.getString('lobby_code');
      if (code != null && code.isNotEmpty) {
        final lobbyRef = firestore.collection('lobbies').doc(code);
        final snap = await lobbyRef.get();
        if (snap.exists) {
          final members =
              (snap.data()?['members'] as Map<String, dynamic>?) ?? {};
          final onlyMe = members.length <= 1 && members.containsKey(uid);
          if (onlyMe && snap.data()?['created_by'] == uid) {
            await lobbyRef.delete();
          } else {
            await lobbyRef.update({'members.$uid': FieldValue.delete()});
          }
        }
      }
    } catch (e, st) {
      await PerformanceMonitor.recordNonFatal(
        e,
        st,
        reason: 'Account deletion: lobby cleanup',
      );
    }

    // 2. user_history altındaki oy belgelerini sil (500'lük partiler halinde)
    final votes = firestore.collection('user_history').doc(uid).collection('votes');
    while (true) {
      final page = await votes.limit(400).get();
      if (page.docs.isEmpty) break;
      final batch = firestore.batch();
      for (final doc in page.docs) {
        batch.delete(doc.reference);
      }
      await batch.commit();
    }

    // 3. Ana kullanıcı profil dokümanını sil
    await firestore.collection('users').doc(uid).delete();

    // 4. Firebase Auth kullanıcısını sil
    await user.delete();

    // 5. Yerel verileri temizle ve yeni anonim oturum aç
    await prefs.clear();
    await FirebaseAuth.instance.signInAnonymously();
  }
}
