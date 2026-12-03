import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'responsive_container.dart';

/// Tek bir seçenek kartı: taraf renginde, basma animasyonlu, responsive büyük kart.
class ChoiceCard extends StatefulWidget {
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
  State<ChoiceCard> createState() => _ChoiceCardState();
}

class _ChoiceCardState extends State<ChoiceCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.choice(widget.label);
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return GestureDetector(
      onTapDown:
          widget.onTap != null ? (_) => setState(() => _pressed = true) : null,
      onTapUp:
          widget.onTap != null ? (_) => setState(() => _pressed = false) : null,
      onTapCancel:
          widget.onTap != null ? () => setState(() => _pressed = false) : null,
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.975 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          opacity: widget.dimmed ? 0.42 : 1.0,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            decoration: BoxDecoration(
              gradient: AppColors.choiceGradient(widget.label),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(
                color: widget.selected
                    ? s.onSurface
                    : Colors.white.withValues(alpha: 0.14),
                width: widget.selected ? 3 : 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: color.withValues(alpha: widget.selected ? 0.34 : 0.16),
                  blurRadius: widget.selected ? 22 : 14,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(25),
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final compact = constraints.maxHeight < 145;
                  final padV = compact ? 12.0 : 20.0;
                  final padH = compact ? 16.0 : 22.0;
                  final fontSize = compact ? 17.0 : 22.0;
                  final watermarkSize = compact ? 115.0 : 170.0;

                  return Stack(
                    children: [
                      // Dev harf: dekoratif filigran
                      Positioned(
                        right: -8,
                        bottom: compact ? -24 : -34,
                        child: Text(
                          widget.label,
                          style: TextStyle(
                            fontSize: watermarkSize,
                            height: 1,
                            fontWeight: FontWeight.w900,
                            color: Colors.white.withValues(alpha: 0.13),
                          ),
                        ),
                      ),
                      Positioned.fill(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(padH, padV, padH, padV),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    width: compact ? 28 : 34,
                                    height: compact ? 28 : 34,
                                    alignment: Alignment.center,
                                    decoration: const BoxDecoration(
                                      color: Colors.white,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      widget.label,
                                      style: TextStyle(
                                        color: color,
                                        fontWeight: FontWeight.w900,
                                        fontSize: compact ? 14 : 16,
                                      ),
                                    ),
                                  ),
                                  const Spacer(),
                                  AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 180),
                                    child: widget.selected
                                        ? Container(
                                            key: const ValueKey('selected'),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 10, vertical: 4),
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(20),
                                            ),
                                            child: Row(
                                              mainAxisSize: MainAxisSize.min,
                                              children: [
                                                Icon(Icons.check_rounded,
                                                    color: color, size: 16),
                                                const SizedBox(width: 4),
                                                Text(
                                                  l10n.selectedBadge,
                                                  style: TextStyle(
                                                    color: color,
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w900,
                                                    letterSpacing: 0.5,
                                                  ),
                                                ),
                                              ],
                                            ),
                                          )
                                        : const SizedBox.shrink(),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Flexible(
                                child: SingleChildScrollView(
                                  child: Text(
                                    widget.text,
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: fontSize,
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
                  );
                },
              ),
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
  final String? selectedChoice;
  final bool isSubmitting;
  final ValueChanged<double> onChanged;
  final VoidCallback onSubmit;

  const PredictionPanel({
    super.key,
    required this.value,
    this.selectedChoice,
    this.isSubmitting = false,
    required this.onChanged,
    required this.onSubmit,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final a = value.round();
    final choiceColor =
        selectedChoice != null ? AppColors.choice(selectedChoice!) : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: s.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.guessCrowdPrompt,
                  style: TextStyle(
                    color: s.onSurfaceVariant,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              if (selectedChoice != null && choiceColor != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: choiceColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    l10n.yourSide(selectedChoice!),
                    style: TextStyle(
                      color: choiceColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text(
                l10n.percentFormatted(a),
                style: const TextStyle(
                  color: AppColors.a,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.8,
                ),
              ),
              const Text(
                ' A',
                style: TextStyle(
                  color: AppColors.a,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
              const Text(
                'B ',
                style: TextStyle(
                  color: AppColors.b,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                l10n.percentFormatted(100 - a),
                style: const TextStyle(
                  color: AppColors.b,
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.8,
                ),
              ),
            ],
          ),
          SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 10,
              activeTrackColor: AppColors.a,
              inactiveTrackColor: AppColors.b,
              thumbColor: Colors.white,
              overlayColor: s.onSurface.withValues(alpha: 0.10),
              thumbShape: const RoundSliderThumbShape(
                enabledThumbRadius: 13,
                elevation: 4,
              ),
              trackShape: const RoundedRectSliderTrackShape(),
            ),
            child: Slider(
              value: value,
              min: 0,
              max: 100,
              divisions: 100,
              onChanged: isSubmitting
                  ? null
                  : (v) {
                      if ((v.round() % 5 == 0) && v.round() != a) {
                        HapticFeedback.selectionClick();
                      }
                      onChanged(v);
                    },
            ),
          ),
          const SizedBox(height: 4),
          FilledButton(
            onPressed: isSubmitting ? null : onSubmit,
            child: isSubmitting
                ? SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      color: s.onPrimary,
                    ),
                  )
                : Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.lock_rounded, size: 18),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          l10n.lockDecision,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}

/// Oy sonrası sonuç: kartlar, kitle yüzdesine göre yüksekliğini (yatayda genişliğini) alır.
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
    final brightness = Theme.of(context).brightness;
    final l10n = AppLocalizations.of(context);
    final percentB = 100 - percentA;
    // Çok küçük bir taraf bile okunabilir kalsın.
    final fa = percentA.clamp(24, 76);
    final fb = 100 - fa;
    final delta = predictedA != null ? (predictedA! - percentA).abs() : null;

    final cardA = _ResultCard(
      label: 'A',
      text: optionA,
      percent: percentA,
      mine: userChoice == 'A',
    );
    final cardB = _ResultCard(
      label: 'B',
      text: optionB,
      percent: percentB,
      mine: userChoice == 'B',
    );

    return Column(
      children: [
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (Responsive.isLandscape(constraints)) {
                return Row(
                  children: [
                    Expanded(flex: fa, child: cardA),
                    const SizedBox(width: 12),
                    Expanded(flex: fb, child: cardB),
                  ],
                );
              }
              return Column(
                children: [
                  Expanded(flex: fa, child: cardA),
                  const SizedBox(height: 12),
                  Expanded(flex: fb, child: cardB),
                ],
              );
            },
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: s.surfaceContainerLow,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: s.outlineVariant),
          ),
          child: Row(
            children: [
              Icon(Icons.groups_2_outlined, size: 18, color: s.onSurfaceVariant),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  l10n.votesCountLabel(totalVotes),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: s.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              if (predictedA != null) ...[
                Text(
                  l10n.yourPredictionA(predictedA!),
                  style: TextStyle(
                    color: s.onSurface,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (delta != null && totalVotes > 0) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: (delta <= 5 ? AppColors.success : AppColors.gold)
                          .withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Text(
                      delta == 0 ? l10n.exactHit : l10n.deltaLabel(delta),
                      style: TextStyle(
                        color: delta <= 5
                            ? AppColors.success
                            : AppColors.goldFor(brightness),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ],
            ],
          ),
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
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        gradient: AppColors.choiceGradient(label),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: mine ? s.onSurface : Colors.white.withValues(alpha: 0.14),
          width: mine ? 3 : 1,
        ),
        boxShadow: [
          BoxShadow(
            color: color.withValues(alpha: mine ? 0.30 : 0.14),
            blurRadius: mine ? 20 : 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(25),
        child: LayoutBuilder(
          builder: (context, c) {
            final veryCompact = c.maxHeight < 108 || c.maxWidth < 190;
            final compact = c.maxHeight < 145 || c.maxWidth < 250;
            final percentSize = veryCompact
                ? 30.0
                : compact
                    ? 38.0
                    : 50.0;
            final textSize = veryCompact ? 13.5 : 16.0;

            return Stack(
              children: [
                Positioned(
                  right: -10,
                  bottom: compact ? -22 : -34,
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: compact ? 100 : 155,
                      height: 1,
                      fontWeight: FontWeight.w900,
                      color: Colors.white.withValues(alpha: 0.11),
                    ),
                  ),
                ),
                Positioned.fill(
                  child: Padding(
                    padding: EdgeInsets.fromLTRB(
                      veryCompact ? 14 : 20,
                      veryCompact ? 10 : 16,
                      veryCompact ? 14 : 20,
                      veryCompact ? 10 : 16,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: TweenAnimationBuilder<int>(
                                  tween: IntTween(begin: 0, end: percent),
                                  duration: const Duration(milliseconds: 650),
                                  curve: Curves.easeOutCubic,
                                  builder: (context, animatedPercent, _) => Text(
                                    l10n.percentFormatted(animatedPercent),
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: percentSize,
                                      height: 1,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: -1.5,
                                    ),
                                  ),
                                ),
                              ),
                            ),
                            if (mine) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 9, vertical: 4),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(20),
                                ),
                                child: Text(
                                  veryCompact
                                      ? l10n.yourChoiceShort
                                      : l10n.yourChoiceBadge,
                                  style: TextStyle(
                                    color: color,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 6),
                        Flexible(
                          child: Text(
                            text,
                            maxLines: veryCompact ? 2 : 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: textSize,
                              height: 1.22,
                              fontWeight: FontWeight.w700,
                            ),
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
      ),
    );
  }
}
