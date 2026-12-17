import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../utils/badge_util.dart';
import '../utils/date_label.dart';
import '../utils/server_time_util.dart';

/// Son 7 günün özeti (puanlanmış oylardan hesaplanır).
class WeekRecap {
  final int votes;
  final int points;
  final double avgMiss;
  final int bestScore;
  final String? bestDate;

  const WeekRecap({
    required this.votes,
    required this.points,
    required this.avgMiss,
    required this.bestScore,
    this.bestDate,
  });

  /// [docs]: (tarih, veri) çiftleri; yalnızca son 7 güne düşenler sayılır.
  static WeekRecap? compute(
    List<(String, Map<String, dynamic>)> docs,
    String today,
  ) {
    final from = DateTime.parse(today).subtract(const Duration(days: 6));
    String two(int n) => n.toString().padLeft(2, '0');
    final fromId = '${from.year}-${two(from.month)}-${two(from.day)}';
    final settled = docs
        .where((d) => d.$1.compareTo(fromId) >= 0 && d.$2['settled'] == true)
        .toList();
    if (settled.isEmpty) return null;
    var points = 0, missSum = 0, best = -1;
    String? bestDate;
    for (final d in settled) {
      final score = (d.$2['earned_score'] as num?)?.toInt() ?? 0;
      points += score;
      missSum += (d.$2['delta'] as num?)?.toInt() ?? 0;
      if (score > best) {
        best = score;
        bestDate = d.$1;
      }
    }
    return WeekRecap(
      votes: settled.length,
      points: points,
      avgMiss: missSum / settled.length,
      bestScore: best,
      bestDate: bestDate,
    );
  }
}

/// Profilde: haftalık özet kartı + rozet koleksiyonu.
class AchievementsSection extends StatelessWidget {
  final BadgeStats stats;

  const AchievementsSection({super.key, required this.stats});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (Firebase.apps.isNotEmpty) ...[
          const _RecapCard(),
          const SizedBox(height: 16),
        ],
        _BadgesCard(stats: stats),
      ],
    );
  }
}

BoxDecoration _cardDecoration(ColorScheme s) => BoxDecoration(
  color: s.surfaceContainerLow,
  borderRadius: BorderRadius.circular(24),
  border: Border.all(color: s.outlineVariant),
);

TextStyle _sectionStyle(ColorScheme s) => TextStyle(
  color: s.onSurfaceVariant,
  fontSize: 11.5,
  fontWeight: FontWeight.w800,
  letterSpacing: 1.4,
);

class _RecapCard extends StatefulWidget {
  const _RecapCard();

  @override
  State<_RecapCard> createState() => _RecapCardState();
}

class _RecapCardState extends State<_RecapCard> {
  late final Future<WeekRecap?> _future = _load();

  Future<WeekRecap?> _load() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    try {
      final snap = await FirebaseFirestore.instance
          .collection('user_history')
          .doc(uid)
          .collection('votes')
          .get();
      final docs = [...snap.docs]..sort((a, b) => b.id.compareTo(a.id));
      return WeekRecap.compute([
        for (final d in docs.take(14)) (d.id, d.data()),
      ], ServerTimeUtil.getTodayDateString());
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return FutureBuilder<WeekRecap?>(
      future: _future,
      builder: (context, snap) {
        final r = snap.data;
        return Container(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
          decoration: _cardDecoration(s),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(l10n.recapTitle, style: _sectionStyle(s)),
              const SizedBox(height: 12),
              if (r == null)
                Text(
                  l10n.recapEmpty,
                  style: TextStyle(color: s.onSurfaceVariant, fontSize: 13.5),
                )
              else ...[
                Row(
                  children: [
                    _Tile(label: l10n.recapVotes, value: '${r.votes}'),
                    _Tile(label: l10n.recapPoints, value: '${r.points}'),
                    _Tile(
                      label: l10n.recapAvgOff,
                      value: '±${l10n.percentFormatted(r.avgMiss.round())}',
                    ),
                  ],
                ),
                if (r.bestDate != null) ...[
                  const SizedBox(height: 10),
                  Text(
                    '${l10n.recapBest}: ${formatDayLabel(r.bestDate!, languageCode: l10n.languageCode)} · ${l10n.leaderboardPoints(r.bestScore)}',
                    style: TextStyle(
                      color: s.onSurfaceVariant,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: () => SharePlus.instance.share(
                      ShareParams(text: l10n.recapShareText(r.votes, r.points)),
                    ),
                    icon: const Icon(Icons.ios_share_rounded, size: 18),
                    label: Text(l10n.recapShare),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

class _Tile extends StatelessWidget {
  final String label;
  final String value;
  const _Tile({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            value,
            style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w900),
          ),
          Text(
            label,
            style: TextStyle(color: s.onSurfaceVariant, fontSize: 12.5),
          ),
        ],
      ),
    );
  }
}

IconData _badgeIcon(BadgeId id) => switch (id) {
  BadgeId.firstVote => Icons.how_to_vote_rounded,
  BadgeId.streak3 => Icons.local_fire_department_rounded,
  BadgeId.streak7 => Icons.whatshot_rounded,
  BadgeId.streak30 => Icons.workspace_premium_rounded,
  BadgeId.bullseye => Icons.gps_fixed_rounded,
  BadgeId.sharpshooter => Icons.track_changes_rounded,
  BadgeId.maverick => Icons.explore_rounded,
  BadgeId.points500 => Icons.bolt_rounded,
  BadgeId.connector => Icons.person_add_alt_1_rounded,
  BadgeId.influencer => Icons.groups_rounded,
};

class _BadgesCard extends StatelessWidget {
  final BadgeStats stats;
  const _BadgesCard({required this.stats});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final brightness = Theme.of(context).brightness;
    final list = BadgeUtil.evaluate(stats);
    final earned = list.where((b) => b.earned).length;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: _cardDecoration(s),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // spaceBetween: sığınca sayaç sağa yaslanır; sığmazsa ikisi de küçülür.
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Text(
                  l10n.badgesTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: _sectionStyle(s),
                ),
              ),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: Text(
                    l10n.badgesEarned(earned, list.length),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.end,
                    style: TextStyle(
                      color: s.onSurfaceVariant,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          LayoutBuilder(
            builder: (context, c) {
              final cols = c.maxWidth >= 480 ? 3 : 2;
              const spacing = 10.0;
              final itemW = ((c.maxWidth - (cols - 1) * spacing) / cols)
                  .clamp(120.0, 260.0);
              return Wrap(
                spacing: spacing,
                runSpacing: 12,
                children: [
                  for (final b in list)
                    SizedBox(
                      width: itemW,
                      child: Tooltip(
                        message: l10n.badgeHint(b.id.name),
                        child: Row(
                          children: [
                            Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: b.earned
                                    ? AppColors.gold.withValues(alpha: 0.20)
                                    : s.surfaceContainerHighest,
                                border: b.earned
                                    ? Border.all(
                                        color: AppColors.gold
                                            .withValues(alpha: 0.55),
                                        width: 1.4,
                                      )
                                    : null,
                                boxShadow: b.earned
                                    ? [
                                        BoxShadow(
                                          color: AppColors.gold
                                              .withValues(alpha: 0.24),
                                          blurRadius: 10,
                                        ),
                                      ]
                                    : null,
                              ),
                              child: Icon(
                                _badgeIcon(b.id),
                                size: 21,
                                color: b.earned
                                    ? AppColors.goldFor(brightness)
                                    : s.onSurfaceVariant.withValues(alpha: 0.5),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.badgeName(b.id.name),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color:
                                          b.earned ? null : s.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    b.earned
                                        ? '✓'
                                        : '${b.current.clamp(0, b.target)}/${b.target}',
                                    style: TextStyle(
                                      color: b.earned
                                          ? AppColors.goldFor(brightness)
                                          : s.onSurfaceVariant,
                                      fontSize: 12,
                                      fontWeight: b.earned
                                          ? FontWeight.w800
                                          : FontWeight.w500,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}
