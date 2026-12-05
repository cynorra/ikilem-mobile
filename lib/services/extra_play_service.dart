import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/server_time_util.dart';
import '../utils/trait_util.dart';

class ExtraQuestion {
  final String id;
  final Map<String, dynamic> data;
  const ExtraQuestion(this.id, this.data);
}

/// "Daha fazla oyna": günlük soruya ek, seriyi/puanı etkilemeyen sorular.
/// Soru havuzu Firestore `extra_questions`; kitle sayaçları RTDB `extra_counts`.
class ExtraPlayService {
  static const freePerDay = 3;
  static const bonusPerAd = 3;

  static String get _today => ServerTimeUtil.getTodayDateString();

  static Future<int> remainingToday() async {
    final prefs = await SharedPreferences.getInstance();
    final used = prefs.getInt('extra_used_$_today') ?? 0;
    final bonus = prefs.getInt('extra_bonus_$_today') ?? 0;
    final left = freePerDay + bonus - used;
    return left < 0 ? 0 : left;
  }

  static Future<void> addBonus() async {
    final prefs = await SharedPreferences.getInstance();
    final key = 'extra_bonus_$_today';
    await prefs.setInt(key, (prefs.getInt(key) ?? 0) + bonusPerAd);
  }

  /// Henüz oynanmamış ilk soru; hepsi oynandıysa null.
  static Future<ExtraQuestion?> nextQuestion() async {
    final prefs = await SharedPreferences.getInstance();
    final seen = (prefs.getStringList('extra_seen') ?? const <String>[]).toSet();
    final snap = await FirebaseFirestore.instance
        .collection('extra_questions')
        .get(const GetOptions(source: Source.serverAndCache));
    final docs = snap.docs
        .where((d) => d.data()['is_active'] != false && !seen.contains(d.id))
        .toList()
      ..sort((a, b) => a.id.compareTo(b.id));
    if (docs.isEmpty) return null;
    return ExtraQuestion(docs.first.id, docs.first.data());
  }

  /// Oyu kaydeder, kişilik özelliklerini işler ve kitle sonucunu döndürür.
  static Future<({int pctA, int total})> vote(
    ExtraQuestion q,
    String choice,
  ) async {
    final ref = FirebaseDatabase.instance.ref('extra_counts/${q.id}');
    final key = choice == 'A' ? 'count_a' : 'count_b';
    await ref.update({
      key: ServerValue.increment(1),
      'total': ServerValue.increment(1),
    });

    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final userRef = FirebaseFirestore.instance.collection('users').doc(uid);
      final data = (await userRef.get()).data();
      final upd = TraitUtil.update(
        current: (data?['traits'] as Map?)?.cast<String, dynamic>(),
        counts: (data?['trait_n'] as Map?)?.cast<String, dynamic>(),
        question: (q.data['traits'] as Map?)?.cast<String, dynamic>(),
        choice: choice,
      );
      await userRef.set(
        {'traits': upd.traits, 'trait_n': upd.counts},
        SetOptions(merge: true),
      );
    }

    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(
      'extra_seen',
      [...(prefs.getStringList('extra_seen') ?? const <String>[]), q.id],
    );
    final usedKey = 'extra_used_$_today';
    await prefs.setInt(usedKey, (prefs.getInt(usedKey) ?? 0) + 1);

    final value = (await ref.get()).value;
    final m = value is Map ? value : const {};
    final a = (m['count_a'] as num?)?.toInt() ?? 0;
    final b = (m['count_b'] as num?)?.toInt() ?? 0;
    final total = a + b;
    return (pctA: total == 0 ? 50 : ((a / total) * 100).round(), total: total);
  }
}
