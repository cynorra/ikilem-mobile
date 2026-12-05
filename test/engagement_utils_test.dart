import 'package:dilemma/utils/badge_util.dart';
import 'package:dilemma/utils/trait_util.dart';
import 'package:dilemma/utils/week_util.dart';
import 'package:dilemma/widgets/achievements_section.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('TraitUtil', () {
    test('ilk oy A: soru özelliği olduğu gibi işlenir', () {
      final r = TraitUtil.update(
        current: null,
        counts: null,
        question: {'risk': 0.6, 'pragmatism': -0.2},
        choice: 'A',
      );
      expect(r.traits['risk'], closeTo(0.6, 1e-9));
      expect(r.traits['pragmatism'], closeTo(-0.2, 1e-9));
      expect(r.counts['risk'], 1);
      expect(r.counts['individualism'], 0); // soruda yok: sayaç artmaz
    });

    test('B seçimi özelliği ters çevirir', () {
      final r = TraitUtil.update(
        current: null,
        counts: null,
        question: {'risk': 0.6},
        choice: 'B',
      );
      expect(r.traits['risk'], closeTo(-0.6, 1e-9));
    });

    test('değerler -1..1 aralığında kalır ve hızla büyüyen alfa 0.15 tabanlı', () {
      var traits = <String, dynamic>{};
      var counts = <String, dynamic>{};
      for (var i = 0; i < 50; i++) {
        final r = TraitUtil.update(
          current: traits,
          counts: counts,
          question: {'risk': 1.0},
          choice: 'A',
        );
        traits = r.traits;
        counts = r.counts;
      }
      expect(traits['risk'] as double, lessThanOrEqualTo(1.0));
      expect(traits['risk'] as double, greaterThan(0.95));
    });

    test('segments: oy sayısı 0 olan eksenler atlanır', () {
      final seg = TraitUtil.segments(
        traits: {'pragmatism': -0.4, 'risk': 0.3},
        counts: {'pragmatism': 3, 'risk': 0, 'individualism': 0},
      );
      expect(seg, ['ideal']);
    });
  });

  group('WeekUtil', () {
    test('pazartesi kimliği', () {
      expect(WeekUtil.weekId('2026-12-05'), '2026-11-30'); // cumartesi
      expect(WeekUtil.weekId('2026-11-30'), '2026-11-30'); // pazartesi
      expect(WeekUtil.weekId('2026-12-06'), '2026-11-30'); // pazar
      expect(WeekUtil.weekId('2026-12-07'), '2026-12-07');
    });
  });

  group('BadgeUtil', () {
    test('ilerleme ve kazanma', () {
      final list = BadgeUtil.evaluate(const BadgeStats(
        votes: 1,
        bestStreak: 4,
        bullseyes: 1,
        totalScore: 120,
      ));
      bool earned(BadgeId id) => list.firstWhere((b) => b.id == id).earned;
      expect(earned(BadgeId.firstVote), isTrue);
      expect(earned(BadgeId.streak3), isTrue);
      expect(earned(BadgeId.streak7), isFalse);
      expect(earned(BadgeId.bullseye), isTrue);
      expect(earned(BadgeId.sharpshooter), isFalse);
      expect(earned(BadgeId.points500), isFalse);
    });

    test('fromUser en iyi seri, güncel seriden küçük olamaz', () {
      final s = BadgeStats.fromUser({'streak': 6, 'best_streak': 2});
      expect(s.bestStreak, 6);
    });
  });

  group('WeekRecap', () {
    test('yalnızca son 7 gün ve puanlanmış oylar', () {
      final r = WeekRecap.compute([
        ('2026-12-05', {'settled': true, 'earned_score': 80, 'delta': 10}),
        ('2026-12-04', {'settled': true, 'earned_score': 100, 'delta': 0}),
        ('2026-12-03', {'settled': false}),
        ('2026-11-20', {'settled': true, 'earned_score': 50, 'delta': 25}),
      ], '2026-12-05');
      expect(r, isNotNull);
      expect(r!.votes, 2);
      expect(r.points, 180);
      expect(r.avgMiss, 5);
      expect(r.bestDate, '2026-12-04');
    });

    test('puanlanmış oy yoksa null', () {
      expect(
        WeekRecap.compute([('2026-12-05', {'settled': false})], '2026-12-05'),
        isNull,
      );
    });
  });
}
