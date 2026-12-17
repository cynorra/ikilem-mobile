import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';
import '../l10n/app_localizations.dart';
import '../services/consent_service.dart';
import '../services/extra_play_service.dart';
import '../services/performance_monitor.dart';
import '../theme/app_theme.dart';
import '../utils/locale_helper.dart';
import '../widgets/dilemma_widgets.dart';
import '../widgets/invite_card.dart';
import '../widgets/premium_motion.dart';
import '../widgets/responsive_container.dart';
import '../widgets/social_share_sheet.dart';

enum _Phase { loading, error, allPlayed, limit, question, result }

/// Seriyi ve puanı etkilemeyen ek ikilemler. Günde 3 ücretsiz; ödüllü reklamla +3.
class ExtraPlayScreen extends StatefulWidget {
  const ExtraPlayScreen({super.key});

  @override
  State<ExtraPlayScreen> createState() => _ExtraPlayScreenState();
}

class _ExtraPlayScreenState extends State<ExtraPlayScreen> {
  _Phase _phase = _Phase.loading;
  ExtraQuestion? _question;
  String? _choice;
  ({int pctA, int total})? _result;
  int _left = 0;
  RewardedAd? _ad;
  bool _adLoading = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadNext();
  }

  @override
  void dispose() {
    _ad?.dispose();
    super.dispose();
  }

  Future<void> _loadNext() async {
    setState(() => _phase = _Phase.loading);
    try {
      _left = await ExtraPlayService.remainingToday();
      if (_left <= 1) _loadAd();
      if (_left <= 0) {
        if (mounted) setState(() => _phase = _Phase.limit);
        return;
      }
      final q = await ExtraPlayService.nextQuestion();
      if (!mounted) return;
      setState(() {
        _question = q;
        _choice = null;
        _result = null;
        _phase = q == null ? _Phase.allPlayed : _Phase.question;
      });
    } catch (e, st) {
      PerformanceMonitor.recordNonFatal(e, st, reason: 'Extra load');
      if (mounted) setState(() => _phase = _Phase.error);
    }
  }

  void _loadAd() {
    if (!AdConfig.hasRewarded ||
        !ConsentService.adsReady.value ||
        _adLoading ||
        _ad != null) {
      return;
    }
    _adLoading = true;
    RewardedAd.load(
      adUnitId: AdConfig.rewardedUnitId,
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _adLoading = false;
          if (!mounted) {
            ad.dispose();
            return;
          }
          setState(() => _ad = ad);
        },
        onAdFailedToLoad: (err) {
          _adLoading = false;
          debugPrint('[AdMob] Extra rewarded failed: ${err.code}');
        },
      ),
    );
  }

  Future<void> _vote(String choice) async {
    if (_busy || _question == null) return;
    HapticFeedback.mediumImpact();
    setState(() {
      _busy = true;
      _choice = choice;
    });
    try {
      final r = await ExtraPlayService.vote(_question!, choice);
      _left = await ExtraPlayService.remainingToday();
      if (_left <= 1) _loadAd();
      if (mounted) {
        setState(() {
          _result = r;
          _phase = _Phase.result;
          _busy = false;
        });
      }
    } catch (e, st) {
      PerformanceMonitor.recordNonFatal(e, st, reason: 'Extra vote');
      if (mounted) {
        setState(() {
          _busy = false;
          _choice = null;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(AppLocalizations.of(context).extraLoadFailed)),
        );
      }
    }
  }

  void _watchAd() {
    final l10n = AppLocalizations.of(context);
    final ad = _ad;
    if (ad == null) {
      _loadAd();
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(l10n.extraAdUnavailable)));
      return;
    }
    _ad = null;
    ad.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) => ad.dispose(),
      onAdFailedToShowFullScreenContent: (ad, err) => ad.dispose(),
    );
    ad.show(
      onUserEarnedReward: (_, _) async {
        await ExtraPlayService.addBonus();
        if (mounted) _loadNext();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final s = Theme.of(context).colorScheme;

    Widget body;
    switch (_phase) {
      case _Phase.loading:
        body = const BrandedLoader(key: ValueKey('loading'));
      case _Phase.error:
        body = _Message(
          key: const ValueKey('error'),
          icon: Icons.wifi_off_rounded,
          text: l10n.extraLoadFailed,
          action: PremiumButton(
            label: l10n.retry,
            icon: Icons.refresh_rounded,
            onPressed: _loadNext,
          ),
        );
      case _Phase.allPlayed:
        body = _Message(
          key: const ValueKey('allPlayed'),
          icon: Icons.emoji_events_rounded,
          text: l10n.extraAllPlayed,
        );
      case _Phase.limit:
        body = _Message(
          key: const ValueKey('limit'),
          icon: Icons.hourglass_bottom_rounded,
          title: l10n.extraLimitTitle,
          text: l10n.extraLimitBody,
          action: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (AdConfig.hasRewarded) ...[
                PremiumButton(
                  label: l10n.extraWatchAd,
                  icon: Icons.play_circle_outline_rounded,
                  gradient: AppColors.choiceGradient('A'),
                  enableSheen: true,
                  onPressed: _watchAd,
                ),
                const SizedBox(height: 10),
              ],
              OutlinedButton.icon(
                onPressed: () async {
                  await InviteSheet.show(context, source: 'extra_limit');
                  if (mounted) _loadNext();
                },
                icon: const Icon(Icons.person_add_alt_1_rounded),
                label: Text(l10n.inviteBannerTitle),
              ),
            ],
          ),
        );
      case _Phase.question:
      case _Phase.result:
        final data = _question!.data;
        final lang = l10n.languageCode;
        final a = LocaleHelper.extractOptionA(data, lang: lang);
        final b = LocaleHelper.extractOptionB(data, lang: lang);
        final done = _phase == _Phase.result;
        final vsBadge = AnimatedOpacity(
          duration: const Duration(milliseconds: 220),
          opacity: _choice == null ? 1.0 : 0.0,
          child: AnimatedScale(
            duration: const Duration(milliseconds: 220),
            scale: _choice == null ? 1.0 : 0.72,
            child: IgnorePointer(
              child: Container(
                width: 42,
                height: 42,
                padding: const EdgeInsets.all(2.2),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const LinearGradient(
                    colors: [AppColors.a, AppColors.b],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.16),
                      blurRadius: 12,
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
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.6,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        body = ListView(
          key: ValueKey('q_${_question!.id}'),
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                decoration: BoxDecoration(
                  color: s.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: s.outlineVariant),
                ),
                child: Text(
                  l10n.extraLeftToday(_left),
                  style: TextStyle(
                    color: s.onSurfaceVariant,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              LocaleHelper.extractTitle(data, lang: lang),
              style: const TextStyle(
                fontSize: 28,
                height: 1.12,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.6,
              ),
            ),
            const SizedBox(height: 16),
            LayoutBuilder(
              builder: (context, c) {
                final wide = c.maxWidth > 560;
                final cardA = SizedBox(
                  height: 156,
                  child: ChoiceCard(
                    label: 'A',
                    text: a,
                    selected: _choice == 'A',
                    dimmed: _choice == 'B',
                    onTap: done || _busy ? null : () => _vote('A'),
                  ),
                );
                final cardB = SizedBox(
                  height: 156,
                  child: ChoiceCard(
                    label: 'B',
                    text: b,
                    selected: _choice == 'B',
                    dimmed: _choice == 'A',
                    onTap: done || _busy ? null : () => _vote('B'),
                  ),
                );
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    if (wide)
                      Row(
                        children: [
                          Expanded(child: cardA),
                          const SizedBox(width: 12),
                          Expanded(child: cardB),
                        ],
                      )
                    else
                      Column(
                        children: [cardA, const SizedBox(height: 12), cardB],
                      ),
                    vsBadge,
                  ],
                );
              },
            ),
            const SizedBox(height: 16),
            if (!done)
              Text(
                l10n.extraNoStreakNote,
                style: TextStyle(color: s.onSurfaceVariant, fontSize: 12.5),
              ),
            if (done && _result != null) ...[
              StaggeredEntrance(
                index: 0,
                child: _CrowdBar(pctA: _result!.pctA, total: _result!.total),
              ),
              const SizedBox(height: 14),
              StaggeredEntrance(
                index: 1,
                child: Row(
                  children: [
                    Expanded(
                      child: PremiumButton(
                        label: l10n.extraNext,
                        icon: Icons.arrow_forward_rounded,
                        enableSheen: true,
                        onPressed: _loadNext,
                      ),
                    ),
                    const SizedBox(width: 10),
                    IconButton.filledTonal(
                      tooltip: l10n.shareChallengeCta,
                      onPressed: () => SocialShareSheet.showDilemma(
                        context,
                        date: l10n.extraScreenTitle,
                        questionTitle: LocaleHelper.extractTitle(data, lang: lang),
                        optionA: a,
                        optionB: b,
                        userChoice: _choice ?? 'A',
                        percentA: _result!.pctA,
                      ),
                      icon: const Icon(Icons.ios_share_rounded),
                      style: IconButton.styleFrom(
                        minimumSize: const Size(54, 54),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ],
        );
    }

    return Scaffold(
      backgroundColor: s.surface,
      body: AmbientDilemmaBackdrop(
        child: Scaffold(
          backgroundColor: Colors.transparent,
          appBar: AppBar(title: Text(l10n.extraScreenTitle)),
          body: ResponsiveContainer(
            maxWidth: 760,
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: body,
            ),
          ),
        ),
      ),
    );
  }
}

class _CrowdBar extends StatelessWidget {
  final int pctA;
  final int total;
  const _CrowdBar({required this.pctA, required this.total});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                '${l10n.percentFormatted(pctA)} A',
                style: const TextStyle(
                  color: AppColors.a,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const Spacer(),
              Text(
                'B ${l10n.percentFormatted(100 - pctA)}',
                style: const TextStyle(
                  color: AppColors.b,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: SizedBox(
              width: double.infinity,
              height: 10,
              child: Row(
                children: [
                  Expanded(
                    flex: pctA.clamp(1, 99),
                    child: Container(color: AppColors.a),
                  ),
                  Expanded(
                    flex: (100 - pctA).clamp(1, 99),
                    child: Container(color: AppColors.b),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            total <= 1 ? l10n.extraFirstVoter : l10n.extraCrowd(pctA, total),
            style: TextStyle(color: s.onSurfaceVariant, fontSize: 13),
          ),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String? title;
  final String text;
  final Widget? action;
  const _Message({
    super.key,
    required this.icon,
    required this.text,
    this.title,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 420),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: s.surfaceContainerLow,
                  shape: BoxShape.circle,
                  border: Border.all(color: s.outlineVariant, width: 1.5),
                ),
                child: Icon(icon, size: 38, color: s.onSurfaceVariant),
              ),
              const SizedBox(height: 18),
              if (title != null) ...[
                Text(
                  title!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w900,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(
                text,
                textAlign: TextAlign.center,
                style: TextStyle(color: s.onSurfaceVariant, height: 1.4),
              ),
              if (action != null) ...[
                const SizedBox(height: 22),
                SizedBox(width: double.infinity, child: action!),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
