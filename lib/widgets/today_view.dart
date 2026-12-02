import 'package:flutter/material.dart';

import '../theme/app_theme.dart';
import 'dilemma_widgets.dart';

/// "Bugün" ekranının görünümü. Veri ve Firebase bilgisi içermez, sadece çizer.
class TodayView extends StatelessWidget {
  final GlobalKey? shareKey;
  final String dayLabel;
  final int streak;
  final String title;
  final String optionA;
  final String optionB;
  final bool hasVoted;
  final String? userChoice;
  final bool showPrediction;
  final double predictedValue;
  final ValueChanged<String> onSelect;
  final ValueChanged<double> onPredict;
  final VoidCallback onSubmit;
  final VoidCallback? onShare;

  /// Oy verildiyse gösterilen sonuç (canlı sayaçlara bağlı widget).
  final Widget? result;

  /// Oy sonrası alt kısım (reklam vb.).
  final Widget? footer;

  const TodayView({
    super.key,
    this.shareKey,
    required this.dayLabel,
    required this.streak,
    required this.title,
    required this.optionA,
    required this.optionB,
    required this.hasVoted,
    required this.userChoice,
    required this.showPrediction,
    required this.predictedValue,
    required this.onSelect,
    required this.onPredict,
    required this.onSubmit,
    this.onShare,
    this.result,
    this.footer,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        children: [
          Expanded(
            child: RepaintBoundary(
              key: shareKey,
              child: Container(
                color: s.surface,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Üst satır: tarih, seri, paylaş
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            dayLabel,
                            style: TextStyle(
                              color: s.onSurfaceVariant,
                              fontSize: 14,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (streak > 0) ...[
                          const Icon(Icons.local_fire_department,
                              color: AppColors.gold, size: 20),
                          const SizedBox(width: 2),
                          Text(
                            '$streak',
                            style: const TextStyle(
                              color: AppColors.gold,
                              fontSize: 15,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                        if (hasVoted && onShare != null)
                          IconButton(
                            visualDensity: VisualDensity.compact,
                            icon: const Icon(Icons.ios_share, size: 22),
                            tooltip: 'Paylaş',
                            onPressed: onShare,
                          ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // Soru
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 30,
                        height: 1.12,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.8,
                      ),
                    ),
                    const SizedBox(height: 18),

                    Expanded(
                      child: hasVoted
                          ? (result ?? const SizedBox.shrink())
                          : Column(
                              children: [
                                Expanded(
                                  child: ChoiceCard(
                                    label: 'A',
                                    text: optionA,
                                    selected: userChoice == 'A',
                                    dimmed: userChoice == 'B',
                                    onTap: () => onSelect('A'),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Expanded(
                                  child: ChoiceCard(
                                    label: 'B',
                                    text: optionB,
                                    selected: userChoice == 'B',
                                    dimmed: userChoice == 'A',
                                    onTap: () => onSelect('B'),
                                  ),
                                ),
                                if (showPrediction) ...[
                                  const SizedBox(height: 12),
                                  PredictionPanel(
                                    value: predictedValue,
                                    onChanged: onPredict,
                                    onSubmit: onSubmit,
                                  ),
                                ],
                              ],
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (hasVoted) ...[
            const SizedBox(height: 10),
            Text(
              "Puanın bu gece 23:59'da netleşir.",
              style: TextStyle(color: s.onSurfaceVariant, fontSize: 13),
            ),
            if (footer != null) ...[
              const SizedBox(height: 10),
              footer!,
            ],
          ],
        ],
      ),
    );
  }
}
