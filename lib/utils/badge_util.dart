/// Rozet tanımları ve kazanma koşulları (hepsi yerel sayaçlardan hesaplanır).
class BadgeStats {
  final int votes;
  final int bestStreak;
  final int totalScore;
  final int bullseyes;
  final int minorityPicks;
  final int invitedFriends;

  const BadgeStats({
    this.votes = 0,
    this.bestStreak = 0,
    this.totalScore = 0,
    this.bullseyes = 0,
    this.minorityPicks = 0,
    this.invitedFriends = 0,
  });

  factory BadgeStats.fromUser(Map<String, dynamic> d) {
    int n(String k) => (d[k] as num?)?.toInt() ?? 0;
    final streak = n('streak');
    final best = n('best_streak');
    return BadgeStats(
      votes: n('vote_count'),
      bestStreak: best > streak ? best : streak,
      totalScore: n('total_score'),
      bullseyes: n('bullseyes'),
      minorityPicks: n('minority_picks'),
      invitedFriends: n('invited_count'),
    );
  }
}

enum BadgeId {
  firstVote,
  streak3,
  streak7,
  streak30,
  bullseye,
  sharpshooter,
  maverick,
  points500,
  connector,
  influencer,
}

class BadgeProgress {
  final BadgeId id;
  final int current;
  final int target;

  const BadgeProgress(this.id, this.current, this.target);

  bool get earned => current >= target;
  double get fraction => target == 0 ? 1 : (current / target).clamp(0.0, 1.0);
}

class BadgeUtil {
  static List<BadgeProgress> evaluate(BadgeStats s) => [
        BadgeProgress(BadgeId.firstVote, s.votes, 1),
        BadgeProgress(BadgeId.streak3, s.bestStreak, 3),
        BadgeProgress(BadgeId.streak7, s.bestStreak, 7),
        BadgeProgress(BadgeId.streak30, s.bestStreak, 30),
        BadgeProgress(BadgeId.bullseye, s.bullseyes, 1),
        BadgeProgress(BadgeId.sharpshooter, s.bullseyes, 5),
        BadgeProgress(BadgeId.maverick, s.minorityPicks, 5),
        BadgeProgress(BadgeId.points500, s.totalScore, 500),
        BadgeProgress(BadgeId.connector, s.invitedFriends, 1),
        BadgeProgress(BadgeId.influencer, s.invitedFriends, 5),
      ];
}
