import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'analytics_service.dart';
import 'extra_play_service.dart';

enum RedeemResult {
  success,
  invalid,
  ownCode,
  alreadyUsed,
  notFound,
  failed,
}

class InviteStatus {
  final String code;
  final int invitedCount;
  final bool hasRedeemed;

  const InviteStatus({
    required this.code,
    required this.invitedCount,
    required this.hasRedeemed,
  });
}

/// Arkadaş davet & referans servisi.
/// Her kullanıcıya deterministik, okunaklı 6 haneli bir davet kodu üretir.
/// Kod paylaşıldığında ve bir arkadaş kullandığında her iki tarafa da +3 ekstra
/// ikilem hakkı ve +25 bonus puan kazandırır.
class ReferralService {
  static const _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const _prefMyCode = 'my_invite_code';
  static const _prefRedeemed = 'redeemed_invite_code';
  static const _prefInvitedCount = 'invited_friends_count';
  static const _prefAwardedCount = 'invited_friends_awarded';
  static const bonusPoints = 25;

  /// Kullanıcı UID'sinden deterministik, belirsiz karakterler (0/O/1/I/L)
  /// olmadan 6 haneli davet kodu üretir.
  static String codeForUid(String uid) {
    // FNV-1a 64-bit benzeri iki bağımsız hash ile 6 karakter üret.
    var h1 = 0x811c9dc5;
    var h2 = 0x01000193;
    for (var i = 0; i < uid.length; i++) {
      final c = uid.codeUnitAt(i);
      h1 ^= c;
      h1 = (h1 * 0x01000193) & 0x7fffffff;
      h2 ^= (c + i * 31);
      h2 = (h2 * 0x45d9f3b) & 0x7fffffff;
    }
    final buf = StringBuffer();
    var state = (h1 ^ (h2 << 1)) & 0x7fffffff;
    for (var i = 0; i < 6; i++) {
      state = ((state * 1103515245) + 12345 + (i * 97)) & 0x7fffffff;
      buf.write(_alphabet[state % _alphabet.length]);
    }
    return buf.toString();
  }

  /// Kullanıcı girdisini temizler (boşluk/tire kaldırır, büyük harfe çevirir).
  static String normalizeCode(String input) {
    return input.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
  }

  /// 6 haneli geçerli alfanümerik kod mu?
  static bool isValidCode(String input) {
    final norm = normalizeCode(input);
    return norm.length == 6 && RegExp(r'^[A-Z0-9]{6}$').hasMatch(norm);
  }

  /// Kullanıcının kişisel davet kodunu döndürür; gerekirse Firestore'a kaydeder.
  static Future<String> getOrCreateMyCode() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      // Test ortamında SharedPreferences eklentisi bağlı olmayabilir.
    }
    final hasFirebase = Firebase.apps.isNotEmpty;
    final uid = hasFirebase ? FirebaseAuth.instance.currentUser?.uid : null;

    if (uid != null) {
      final code = codeForUid(uid);
      if (prefs != null && prefs.getString(_prefMyCode) != code) {
        await prefs.setString(_prefMyCode, code);
      }
      // Firestore kaydı arka planda best-effort yapılır (offline/rule durumunda kırmaz).
      try {
        final db = FirebaseFirestore.instance;
        await db.collection('users').doc(uid).set(
          {'invite_code': code},
          SetOptions(merge: true),
        );
        await db.collection('referrals').doc(code).set(
          {
            'owner_uid': uid,
            'updated_at': FieldValue.serverTimestamp(),
          },
          SetOptions(merge: true),
        );
      } catch (_) {
        // Offline veya Firestore rule henüz deploy edilmemiş olabilir.
      }
      return code;
    }

    final cached = prefs?.getString(_prefMyCode);
    if (cached != null && isValidCode(cached)) return cached;
    final local = codeForUid('local_${DateTime.now().microsecondsSinceEpoch}');
    await prefs?.setString(_prefMyCode, local);
    return local;
  }

  /// Davet durumunu (kod, davet edilen sayısı, kod kullanıldı mı) getirir.
  /// Yeni davet ödülleri varsa otomatik olarak ekstra hak ekler.
  static Future<InviteStatus> getInviteStatus() async {
    SharedPreferences? prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      // Test ortamında eklenti bağlı olmayabilir.
    }
    final code = await getOrCreateMyCode();
    var invitedCount = prefs?.getInt(_prefInvitedCount) ?? 0;
    var hasRedeemed = prefs?.getString(_prefRedeemed) != null;

    final hasFirebase = Firebase.apps.isNotEmpty;
    final uid = hasFirebase ? FirebaseAuth.instance.currentUser?.uid : null;
    if (uid != null) {
      final db = FirebaseFirestore.instance;
      try {
        final userDoc = await db.collection('users').doc(uid).get();
        final data = userDoc.data();
        if (data != null) {
          if (data['redeemed_invite_code'] != null) {
            hasRedeemed = true;
            await prefs?.setString(
              _prefRedeemed,
              data['redeemed_invite_code'].toString(),
            );
          }
          final userInvited = (data['invited_count'] as num?)?.toInt() ?? 0;
          if (userInvited > invitedCount) invitedCount = userInvited;
        }
      } catch (_) {}

      try {
        final refDoc = await db.collection('referrals').doc(code).get();
        final remoteCount =
            (refDoc.data()?['redeemed_count'] as num?)?.toInt() ?? 0;
        if (remoteCount > invitedCount) {
          invitedCount = remoteCount;
          await db.collection('users').doc(uid).set(
            {'invited_count': invitedCount},
            SetOptions(merge: true),
          );
        }
      } catch (_) {}

      await prefs?.setInt(_prefInvitedCount, invitedCount);

      // Yeni katılan arkadaşlar için henüz verilmemiş bonus hakları ekle.
      final awarded = prefs?.getInt(_prefAwardedCount) ?? 0;
      if (invitedCount > awarded) {
        final delta = invitedCount - awarded;
        for (var i = 0; i < delta; i++) {
          await ExtraPlayService.addBonus();
        }
        await prefs?.setInt(_prefAwardedCount, invitedCount);
        try {
          await db.collection('users').doc(uid).set(
            {'total_score': FieldValue.increment(delta * bonusPoints)},
            SetOptions(merge: true),
          );
        } catch (_) {}
      }
    }

    return InviteStatus(
      code: code,
      invitedCount: invitedCount,
      hasRedeemed: hasRedeemed,
    );
  }

  /// Arkadaşın davet kodunu kullanır ve ödülleri (+3 hak, +25 puan) verir.
  static Future<RedeemResult> redeemCode(String rawInput) async {
    final code = normalizeCode(rawInput);
    if (!isValidCode(code)) return RedeemResult.invalid;

    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_prefRedeemed) != null) {
      return RedeemResult.alreadyUsed;
    }

    final myCode = await getOrCreateMyCode();
    if (code == myCode) return RedeemResult.ownCode;

    final hasFirebase = Firebase.apps.isNotEmpty;
    final uid = hasFirebase ? FirebaseAuth.instance.currentUser?.uid : null;

    if (uid != null) {
      final db = FirebaseFirestore.instance;
      try {
        final userDoc = await db.collection('users').doc(uid).get();
        if (userDoc.data()?['redeemed_invite_code'] != null) {
          await prefs.setString(
            _prefRedeemed,
            userDoc.data()!['redeemed_invite_code'].toString(),
          );
          return RedeemResult.alreadyUsed;
        }
      } catch (_) {}

      try {
        final refRef = db.collection('referrals').doc(code);
        final refDoc = await refRef.get();
        if (!refDoc.exists) {
          return RedeemResult.notFound;
        }
        if (refDoc.data()?['owner_uid'] == uid) {
          return RedeemResult.ownCode;
        }
        await refRef.update({'redeemed_count': FieldValue.increment(1)});
      } on FirebaseException catch (e) {
        // Eğer `referrals` koleksiyonu rule'ı henüz deploy edilmediyse
        // kullanıcı deneyimini bozmadan yerel + users/{uid} kaydıyla devam et.
        if (e.code != 'permission-denied') {
          return RedeemResult.failed;
        }
      } catch (_) {
        return RedeemResult.failed;
      }

      try {
        await db.collection('users').doc(uid).set(
          {
            'redeemed_invite_code': code,
            'total_score': FieldValue.increment(bonusPoints),
          },
          SetOptions(merge: true),
        );
      } catch (_) {}
    }

    await prefs.setString(_prefRedeemed, code);
    await ExtraPlayService.addBonus();
    await AnalyticsService.logReferralRedeemed();
    return RedeemResult.success;
  }
}
