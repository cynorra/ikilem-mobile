import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../utils/date_label.dart';
import 'premium_motion.dart';
import 'responsive_container.dart';

class ArchiveItem {
  final String date; // yyyy-MM-dd
  final String choice; // 'A' / 'B'
  final num? predictedA;
  final num? score;

  const ArchiveItem({
    required this.date,
    required this.choice,
    this.predictedA,
    this.score,
  });
}

/// Geçmiş kararlar listesi (veri içermez).
class ArchiveList extends StatelessWidget {
  final List<ArchiveItem> items;

  const ArchiveList({super.key, required this.items});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final l10n = AppLocalizations.of(context);

    final total = items.length;
    final countA = items.where((e) => e.choice == 'A').length;
    final countB = total - countA;
    final pctA = total > 0 ? ((countA / total) * 100).round() : 50;
    final totalScore = items.fold<int>(
      0,
      (sum, e) => sum + (e.score?.toInt() ?? 0),
    );

    return ResponsiveContainer(
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
        itemCount: items.length + 1,
        separatorBuilder: (_, index) => SizedBox(height: index == 0 ? 16 : 10),
        itemBuilder: (context, i) {
          if (i == 0) {
            return StaggeredEntrance(
              index: 0,
              child: Container(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
              decoration: BoxDecoration(
                color: s.surfaceContainerLow,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: s.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        l10n.decisionsCount(total),
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const Spacer(),
                      if (totalScore > 0)
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.gold.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Text(
                            l10n.earnedScorePoints(totalScore),
                            style: TextStyle(
                              color: AppColors.goldFor(brightness),
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(6),
                    child: SizedBox(
                      height: 8,
                      child: Row(
                        children: [
                          if (countA > 0)
                            Expanded(
                              flex: countA,
                              child: Container(color: AppColors.a),
                            ),
                          if (countA > 0 && countB > 0)
                            Container(width: 2, color: s.surface),
                          if (countB > 0)
                            Expanded(
                              flex: countB,
                              child: Container(color: AppColors.b),
                            ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        '${l10n.percentFormatted(pctA)} A ($countA)',
                        style: const TextStyle(
                          color: AppColors.a,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      Text(
                        '${l10n.percentFormatted(100 - pctA)} B ($countB)',
                        style: const TextStyle(
                          color: AppColors.b,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            );
          }

          final it = items[i - 1];
          return StaggeredEntrance(
            index: i,
            child: Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: s.surfaceContainerLow,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: s.outlineVariant),
            ),
            child: Row(
              children: [
                Container(
                  width: 46,
                  height: 46,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    gradient: AppColors.choiceGradient(it.choice),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    it.choice,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        formatDayLabel(
                          it.date,
                          languageCode: l10n.languageCode,
                        ),
                        style: const TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      if (it.predictedA != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          l10n.yourPredictionA(it.predictedA!),
                          style: TextStyle(
                            color: s.onSurfaceVariant,
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (it.score != null)
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      '+${it.score}',
                      style: TextStyle(
                        color: AppColors.goldFor(brightness),
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  )
                else
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: s.surfaceContainer,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      l10n.pendingLabel,
                      style: TextStyle(
                        color: s.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          );
        },
      ),
    );
  }
}

/// Boş durum: sade, marka renkli.
class EmptyState extends StatelessWidget {
  final IconData icon;
  final String title;
  final String message;

  const EmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return ResponsiveContainer(
      maxWidth: 460,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 88,
                height: 88,
                decoration: BoxDecoration(
                  color: s.surfaceContainerLow,
                  shape: BoxShape.circle,
                  border: Border.all(color: s.outlineVariant, width: 1.5),
                ),
                child: Icon(icon, size: 38, color: s.onSurfaceVariant),
              ),
              const SizedBox(height: 20),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: s.onSurfaceVariant,
                  fontSize: 15,
                  height: 1.38,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
