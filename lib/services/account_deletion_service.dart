import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:shared_preferences/shared_preferences.dart';

class AccountDeletionService {
  static Future<void> deleteEntireUserData() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final uid = user.uid;
    final firestore = FirebaseFirestore.instance;

    // 1. user_history altındaki oy belgelerini sil
    final historyDocs = await firestore
        .collection('user_history')
        .doc(uid)
        .collection('votes')
        .get();

    final batch = firestore.batch();
    for (final doc in historyDocs.docs) {
      batch.delete(doc.reference);
    }

    // 2. Ana kullanıcı profil dokümanını sil
    batch.delete(firestore.collection('users').doc(uid));
    await batch.commit();

    // 3. Yerel SharedPreferences verilerini temizle
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    // 4. Firebase Auth kullanıcısını sil ve yeni anonim session aç
    await user.delete();
    await FirebaseAuth.instance.signInAnonymously();
  }
}
