/// Kişilik eksenleri: her soru A tarafının eğilimini taşır, A seçilirse +,
/// B seçilirse - yönünde kullanıcının özelliğine işlenir.
class TraitUtil {
  static const axes = ['pragmatism', 'risk', 'individualism'];

  /// Üç eksen için "pozitif" / "negatif" kutup anahtarları (RTDB segmentleri).
  static const positiveKey = {
    'pragmatism': 'prag',
    'risk': 'risk',
    'individualism': 'indiv',
  };
  static const negativeKey = {
    'pragmatism': 'ideal',
    'risk': 'cautious',
    'individualism': 'comm',
  };

  /// Üstel hareketli ortalama: ilk oylar hızlı, sonrakiler yavaş oturur.
  static double _alpha(int n) {
    final a = 1 / (n + 1);
    return a < 0.15 ? 0.15 : a;
  }

  /// Oy sonrası yeni özellik değerleri ve eksen başına oy sayıları.
  static ({Map<String, double> traits, Map<String, int> counts}) update({
    required Map<String, dynamic>? current,
    required Map<String, dynamic>? counts,
    required Map<String, dynamic>? question,
    required String choice,
  }) {
    final sign = choice == 'A' ? 1.0 : -1.0;
    final outTraits = <String, double>{};
    final outCounts = <String, int>{};
    for (final axis in axes) {
      final cur = (current?[axis] as num?)?.toDouble() ?? 0.0;
      final n = (counts?[axis] as num?)?.toInt() ?? 0;
      final q = (question?[axis] as num?)?.toDouble();
      if (q == null) {
        outTraits[axis] = cur;
        outCounts[axis] = n;
        continue;
      }
      final a = _alpha(n);
      outTraits[axis] = (cur * (1 - a) + sign * q * a).clamp(-1.0, 1.0);
      outCounts[axis] = n + 1;
    }
    return (traits: outTraits, counts: outCounts);
  }

  /// Kullanıcının oy öncesi kutupları (oy sayısı 0 olan eksenler atlanır).
  static List<String> segments({
    required Map<String, dynamic>? traits,
    required Map<String, dynamic>? counts,
  }) {
    final out = <String>[];
    for (final axis in axes) {
      final n = (counts?[axis] as num?)?.toInt() ?? 0;
      if (n == 0) continue;
      final v = (traits?[axis] as num?)?.toDouble() ?? 0.0;
      out.add(v >= 0 ? positiveKey[axis]! : negativeKey[axis]!);
    }
    return out;
  }
}
