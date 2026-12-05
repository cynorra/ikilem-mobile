import '../services/consent_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

import '../config/ad_config.dart';
import '../l10n/app_localizations.dart';
import '../services/extra_play_service.dart';
import '../services/performance_monitor.dart';
import '../theme/app_theme.dart';
import '../utils/locale_helper.dart';
import '../widgets/dilemma_widgets.dart';
import '../widgets/premium_motion.dart';
import '../widgets/responsive_container.dart';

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
      if (_left <= 0) {
        _loadAd();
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
          _ad = ad;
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
        body = const BrandedLoader();
      case _Phase.error:
        body = _Message(
          icon: Icons.wifi_off_rounded,
          text: l10n.extraLoadFailed,
          action: FilledButton.icon(
            onPressed: _loadNext,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(l10n.retry),
          ),
        );
      case _Phase.allPlayed:
        body = _Message(
          icon: Icons.emoji_events_rounded,
          text: l10n.extraAllPlayed,
        );
      case _Phase.limit:
        body = _Message(
          icon: Icons.hourglass_bottom_rounded,
          title: l10n.extraLimitTitle,
          text: l10n.extraLimitBody,
          action: AdConfig.hasRewarded
              ? FilledButton.icon(
                  onPressed: _watchAd,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.a,
                    foregroundColor: Colors.white,
                  ),
                  icon: const Icon(Icons.play_circle_outline_rounded),
                  label: Text(l10n.extraWatchAd),
                )
              : null,
        );
      case _Phase.question:
      case _Phase.result:
        final data = _question!.data;
        final lang = l10n.languageCode;
        final a = LocaleHelper.extractOptionA(data, lang: lang);
        final b = LocaleHelper.extractOptionB(data, lang: lang);
        final done = _phase == _Phase.result;
        body = ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Text(
              l10n.extraLeftToday(_left),
              style: TextStyle(
                color: s.onSurfaceVariant,
                fontSize: 13,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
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
                  height: 150,
                  child: ChoiceCard(
                    label: 'A',
                    text: a,
                    selected: _choice == 'A',
                    dimmed: _choice == 'B',
                    onTap: done || _busy ? null : () => _vote('A'),
                  ),
                );
                final cardB = SizedBox(
                  height: 150,
                  child: ChoiceCard(
                    label: 'B',
                    text: b,
                    selected: _choice == 'B',
                    dimmed: _choice == 'A',
                    onTap: done || _busy ? null : () => _vote('B'),
                  ),
                );
                return wide
                    ? Row(
                        children: [
                          Expanded(child: cardA),
                          const SizedBox(width: 12),
                          Expanded(child: cardB),
                        ],
                      )
                    : Column(
                        children: [cardA, const SizedBox(height: 12), cardB],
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
              _CrowdBar(pctA: _result!.pctA, total: _result!.total),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _loadNext,
                icon: const Icon(Icons.arrow_forward_rounded),
                label: Text(l10n.extraNext),
              ),
            ],
          ],
        );
    }

    // Ayrı bir rota olduğu için kabuğun arka planı yok: tema yüzeyini kullan.
    return Scaffold(
      appBar: AppBar(title: Text(l10n.extraScreenTitle)),
      body: ResponsiveContainer(maxWidth: 760, child: body),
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
    return Column(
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
        const SizedBox(height: 6),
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
    );
  }
}

class _Message extends StatelessWidget {
  final IconData icon;
  final String? title;
  final String text;
  final Widget? action;
  const _Message({
    required this.icon,
    required this.text,
    this.title,
    this.action,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 52, color: s.onSurfaceVariant),
            const SizedBox(height: 14),
            if (title != null) ...[
              Text(
                title!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 8),
            ],
            Text(
              text,
              textAlign: TextAlign.center,
              style: TextStyle(color: s.onSurfaceVariant, height: 1.4),
            ),
            if (action != null) ...[const SizedBox(height: 20), action!],
          ],
        ),
      ),
    );
  }
}
