import 'package:flutter_test/flutter_test.dart';
import 'package:dilemma/utils/streak_util.dart';

void main() {
  const today = '2026-12-04';

  test('previousDay crosses month boundary', () {
    expect(StreakUtil.previousDay('2026-12-01'), '2026-11-30');
  });

  test('nextStreak continues, keeps, or restarts', () {
    expect(StreakUtil.nextStreak(5, '2026-12-03', today), 6);
    expect(StreakUtil.nextStreak(5, today, today), 5);
    expect(StreakUtil.nextStreak(5, '2026-12-01', today), 1);
    expect(StreakUtil.nextStreak(0, null, today), 1);
  });

  test('effective is 0 once the streak is broken', () {
    expect(StreakUtil.effective(5, '2026-12-03', today), 5);
    expect(StreakUtil.effective(5, '2026-12-02', today), 0);
  });

  test('isRecoverable needs a broken streak of at least 2 days', () {
    expect(StreakUtil.isRecoverable(5, '2026-12-02', today), isTrue);
    expect(StreakUtil.isRecoverable(1, '2026-12-02', today), isFalse);
    expect(StreakUtil.isRecoverable(5, '2026-12-03', today), isFalse);
    expect(StreakUtil.isRecoverable(5, null, today), isFalse);
  });
}
