import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'dilemma_widgets.dart';
import 'premium_motion.dart';
import 'responsive_container.dart';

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
  final bool isSubmitting;
  final double predictedValue;
  final ValueChanged<String> onSelect;
  final ValueChanged<double> onPredict;
  final VoidCallback onSubmit;
  final VoidCallback? onShare;
  final VoidCallback? onInvite;

  /// Oy verildiyse gösterilen sonuç (canlı sayaçlara bağlı widget).
  final Widget? result;

  /// Oy sonrası alt kısım (reklam vb.).
  final Widget? footer;

  /// Oy sonrası kişilik kırılımı kartı.
  final Widget? insight;

  /// Oy sonrası "daha fazla oyna" girişi.
  final Widget? playMore;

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
    this.isSubmitting = false,
    required this.predictedValue,
    required this.onSelect,
    required this.onPredict,
    required this.onSubmit,
    this.onShare,
    this.onInvite,
    this.result,
    this.footer,
    this.insight,
    this.playMore,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final l10n = AppLocalizations.of(context);

    final cardA = ChoiceCard(
      label: 'A',
      text: optionA,
      selected: userChoice == 'A',
      dimmed: userChoice == 'B',
      onTap: () => onSelect('A'),
    );
    final cardB = ChoiceCard(
      label: 'B',
      text: optionB,
      selected: userChoice == 'B',
      dimmed: userChoice == 'A',
      onTap: () => onSelect('B'),
    );

    final vsBadge = AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: userChoice == null ? 1.0 : 0.0,
      child: AnimatedScale(
        duration: const Duration(milliseconds: 220),
        scale: userChoice == null ? 1.0 : 0.72,
        child: IgnorePointer(
          child: Container(
            width: 46,
            height: 46,
            padding: const EdgeInsets.all(2.5),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: const LinearGradient(
                colors: [AppColors.a, AppColors.b],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.18),
                  blurRadius: 14,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Container(
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: s.surface,
                shape: BoxShape.circle,
              ),
              child: Text(
                l10n.vsBadge,
                style: TextStyle(
                  color: s.onSurface,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.6,
                ),
              ),
            ),
          ),
        ),
      ),
    );

    return ResponsiveContainer(
      maxWidth: 760,
      child: LayoutBuilder(
        builder: (context, outerConstraints) {
          final isLandscape = Responsive.isLandscape(outerConstraints);

          return Padding(
            padding: EdgeInsets.fromLTRB(20, isLandscape ? 8 : 12, 20, 12),
            child: Column(
              children: [
                Expanded(
                  child: RepaintBoundary(
                    key: shareKey,
                    child: Container(
                      color: Colors.transparent,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          // Üst satır: tarih rozeti, seri rozeti, paylaş
                          Row(
                            children: [
                              Expanded(
                                child: Align(
                                  alignment: Alignment.centerLeft,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: s.surfaceContainerLow,
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(
                                        color: s.outlineVariant,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Container(
                                          width: 7,
                                          height: 7,
                                          decoration: const BoxDecoration(
                                            color: AppColors.a,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                        const SizedBox(width: 7),
                                        Flexible(
                                          child: Text(
                                            dayLabel,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              color: s.onSurfaceVariant,
                                              fontSize: 13,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (streak > 0)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 11,
                                    vertical: 6,
                                  ),
                                  decoration: BoxDecoration(
                                    color: AppColors.gold.withValues(
                                      alpha: 0.16,
                                    ),
                                    borderRadius: BorderRadius.circular(20),
                                    border: Border.all(
                                      color: AppColors.gold.withValues(
                                        alpha: 0.3,
                                      ),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        Icons.local_fire_department_rounded,
                                        color: AppColors.goldFor(brightness),
                                        size: 18,
                                      ),
                                      const SizedBox(width: 3),
                                      Text(
                                        '$streak',
                                        style: TextStyle(
                                          color: AppColors.goldFor(brightness),
                                          fontSize: 14,
                                          fontWeight: FontWeight.w900,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              if (onInvite != null) ...[
                                const SizedBox(width: 8),
                                PremiumIconPill(
                                  icon: Icons.person_add_alt_1_rounded,
                                  tooltip: l10n.inviteBannerTitle,
                                  onPressed: onInvite,
                                ),
                              ],
                              if (hasVoted && onShare != null) ...[
                                const SizedBox(width: 8),
                                PremiumIconPill(
                                  icon: Icons.ios_share_rounded,
                                  tooltip: l10n.shareStoryTooltip,
                                  onPressed: onShare,
                                ),
                              ],
                            ],
                          ),
                          SizedBox(height: isLandscape ? 6 : 12),

                          // Soru başlığı
                          Text(
                            title,
                            maxLines: isLandscape ? 2 : 3,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: isLandscape ? 24 : 30,
                              height: 1.12,
                              fontWeight: FontWeight.w900,
                              letterSpacing: -0.8,
                            ),
                          ),
                          SizedBox(height: isLandscape ? 10 : 16),

                          Expanded(
                            child: AnimatedSwitcher(
                              duration: const Duration(milliseconds: 360),
                              switchInCurve: Curves.easeOutCubic,
                              switchOutCurve: Curves.easeInCubic,
                              transitionBuilder: (child, anim) =>
                                  FadeTransition(
                                    opacity: anim,
                                    child: ScaleTransition(
                                      scale: Tween<double>(
                                        begin: 0.96,
                                        end: 1.0,
                                      ).animate(anim),
                                      child: child,
                                    ),
                                  ),
                              child: hasVoted
                                  ? KeyedSubtree(
                                      key: const ValueKey('result'),
                                      child: result ?? const SizedBox.shrink(),
                                    )
                                  : KeyedSubtree(
                                      key: const ValueKey('vote'),
                                      child: Column(
                                        children: [
                                          Expanded(
                                            child: Stack(
                                              alignment: Alignment.center,
                                              children: [
                                                if (isLandscape)
                                                  Row(
                                                    children: [
                                                      Expanded(child: cardA),
                                                      const SizedBox(width: 12),
                                                      Expanded(child: cardB),
                                                    ],
                                                  )
                                                else
                                                  Column(
                                                    children: [
                                                      Expanded(child: cardA),
                                                      const SizedBox(
                                                        height: 12,
                                                      ),
                                                      Expanded(child: cardB),
                                                    ],
                                                  ),
                                                vsBadge,
                                              ],
                                            ),
                                          ),
                                          AnimatedSize(
                                            duration: const Duration(
                                              milliseconds: 280,
                                            ),
                                            curve: Curves.easeOutCubic,
                                            child: showPrediction
                                                ? Padding(
                                                    padding:
                                                        const EdgeInsets.only(
                                                          top: 12,
                                                        ),
                                                    child: PredictionPanel(
                                                      value: predictedValue,
                                                      selectedChoice:
                                                          userChoice,
                                                      isSubmitting:
                                                          isSubmitting,
                                                      onChanged: onPredict,
                                                      onSubmit: onSubmit,
                                                    ),
                                                  )
                                                : const SizedBox.shrink(),
                                          ),
                                        ],
                                      ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                if (hasVoted) ...[
                  const SizedBox(height: 8),
                  // Alt alan küçük ekranlarda sonucu ezmesin diye sınırlı ve kaydırılabilir.
                  ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: outerConstraints.maxHeight * 0.46,
                    ),
                    child: SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          ?insight,
                          if (insight != null) const SizedBox(height: 8),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.schedule_rounded,
                                size: 14,
                                color: s.onSurfaceVariant,
                              ),
                              const SizedBox(width: 5),
                              Flexible(
                                child: Text(
                                  l10n.scoreSettlesMidnight,
                                  textAlign: TextAlign.center,
                                  style: TextStyle(
                                    color: s.onSurfaceVariant,
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (onShare != null) ...[
                            const SizedBox(height: 10),
                            PremiumButton(
                              label: l10n.shareChallengeCta,
                              icon: Icons.auto_awesome_rounded,
                              enableSheen: true,
                              gradient: const LinearGradient(
                                colors: [AppColors.a, AppColors.b],
                              ),
                              onPressed: onShare,
                            ),
                          ],
                          if (playMore != null) ...[
                            const SizedBox(height: 8),
                            playMore!,
                          ],
                          ?footer,
                        ],
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
