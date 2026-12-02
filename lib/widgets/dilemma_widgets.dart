import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Tek bir seçenek kartı: tüm genişliği kaplayan, taraf renginde büyük kart.
class ChoiceCard extends StatelessWidget {
  final String label; // 'A' veya 'B'
  final String text;
  final bool selected;
  final bool dimmed;
  final VoidCallback? onTap;

  const ChoiceCard({
    super.key,
    required this.label,
    required this.text,
    this.selected = false,
    this.dimmed = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.choice(label);
    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 200),
        opacity: dimmed ? 0.45 : 1,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(28),
            border: Border.all(
              color: selected
                  ? Theme.of(context).colorScheme.onSurface
                  : Colors.transparent,
              width: 3,
            ),
          ),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(25),
            child: Stack(
              children: [
                // Dev harf: dekoratif filigran
                Positioned(
                  right: -8,
                  bottom: -34,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 170,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      color: Colors.white.withValues(alpha: 0.14),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(22, 20, 22, 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 34,
                              height: 34,
                              alignment: Alignment.center,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                              child: Text(
                                label,
                                style: TextStyle(
                                  color: color,
                                  fontWeight: FontWeight.w900,
                                  fontSize: 16,
                                ),
                              ),
                            ),
                            const Spacer(),
                            if (selected)
                              const Icon(Icons.check_circle,
                                  color: Colors.white, size: 28),
                          ],
                        ),
                        const Spacer(),
                        Flexible(
                          child: SingleChildScrollView(
                            child: Text(
                              text,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 22,
                                height: 1.2,
                                fontWeight: FontWeight.w800,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Seçimden sonra açılan kitle tahmini paneli.
class PredictionPanel extends StatelessWidget {
  final double value; // A'nın tahmini yüzdesi (0-100)
  final ValueChanged<double> onChanged;
  final VoidCallback onSubmit;

  const PredictionPanel({
    super.key,
    required this.value,
    required this.onChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final a = value.round();
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 16),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Sence kitle ne seçecek?',
            style: TextStyle(
              color: s.onSurfaceVariant,
              fontSize: 14,
              fontWeight: FontWeight.w600,
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text('%$a',
                  style: const TextStyle(
                      color: AppColors.a,
                      fontSize: 30,
                      fontWeight: FontWeight.w900)),
              const Text(' A',
                  style: TextStyle(
                      color: AppColors.a,
                      fontSize: 14,
                      fontWeight: FontWeight.w800)),
              const Spacer(),
              const Text('B ',
                  style: TextStyle(
                      color: AppColors.b,
                      fontSize: 14,
                      fontWeight: FontWeight.w800)),
              Text('%${100 - a}',
                  style: const TextStyle(
                      color: AppColors.b,
                      fontSize: 30,
                      fontWeight: FontWeight.w900)),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 10,
              activeTrackColor: AppColors.a,
              inactiveTrackColor: AppColors.b,
              thumbColor: Colors.white,
              overlayColor: Colors.white.withValues(alpha: 0.12),
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 13,
                elevation: 3,
              ),
              trackShape: const RoundedRectSliderTrackShape(),
            ),
            child: Slider(
              value: value,
              min: 0,
              max: 100,
              divisions: 100,
              onChanged: onChanged,
            ),
          ),
          const SizedBox(height: 6),
          FilledButton(
            onPressed: onSubmit,
            child: const Text('Kararımı kilitle'),
          ),
        ],
      ),
    );
  }
}

/// Oy sonrası sonuç: kartlar, kitle yüzdesine göre yüksekliğini alır.
class ResultPanel extends StatelessWidget {
  final String optionA;
  final String optionB;
  final int percentA;
  final int totalVotes;
  final String userChoice;
  final int? predictedA;

  const ResultPanel({
    super.key,
    required this.optionA,
    required this.optionB,
    required this.percentA,
    required this.totalVotes,
    required this.userChoice,
    this.predictedA,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final percentB = 100 - percentA;
    // Çok küçük bir taraf bile okunabilir kalsın.
    final fa = percentA.clamp(22, 78);
    final fb = 100 - fa;

    return Column(
      children: [
        Expanded(
          child: Column(
            children: [
              Expanded(
                flex: fa,
                child: _ResultCard(
                  label: 'A',
                  text: optionA,
                  percent: percentA,
                  mine: userChoice == 'A',
                ),
              ),
              const SizedBox(height: 12),
              Expanded(
                flex: fb,
                child: _ResultCard(
                  label: 'B',
                  text: optionB,
                  percent: percentB,
                  mine: userChoice == 'B',
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Icon(Icons.groups_2_outlined, size: 18, color: s.onSurfaceVariant),
            const SizedBox(width: 6),
            Text(
              totalVotes == 1 ? '1 kişi oy verdi' : '$totalVotes kişi oy verdi',
              style: TextStyle(
                  color: s.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w600),
            ),
            const Spacer(),
            if (predictedA != null)
              Text(
                'Tahminin %$predictedA A',
                style: TextStyle(
                    color: s.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w600),
              ),
          ],
        ),
      ],
    );
  }
}

class _ResultCard extends StatelessWidget {
  final String label;
  final String text;
  final int percent;
  final bool mine;

  const _ResultCard({
    required this.label,
    required this.text,
    required this.percent,
    required this.mine,
  });

  @override
  Widget build(BuildContext context) {
    final color = AppColors.choice(label);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: mine
              ? Theme.of(context).colorScheme.onSurface
              : Colors.transparent,
          width: 3,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(22, 16, 22, 16),
      child: LayoutBuilder(
        builder: (context, c) => SingleChildScrollView(
          physics: const NeverScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: c.maxHeight),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    Text(
                      '%$percent',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 52,
                        height: 1,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.5,
                      ),
                    ),
                    const Spacer(),
                    if (mine)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(
                          'SENİN SEÇİMİN',
                          style: TextStyle(
                            color: color,
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.6,
                          ),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    height: 1.25,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
