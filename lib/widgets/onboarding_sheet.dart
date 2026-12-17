import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../services/analytics_service.dart';
import '../services/referral_service.dart';
import '../theme/app_theme.dart';
import 'premium_motion.dart';

/// Yeni kullanıcılar için 3 adımlı hızlı karşılama ve ilk gün davet kodu alanı.
class OnboardingSheet {
  static const _prefSeen = 'onboarding_seen_v1';

  static Future<bool> showIfNeeded(BuildContext context) async {
    SharedPreferences prefs;
    try {
      prefs = await SharedPreferences.getInstance();
    } catch (_) {
      return false;
    }
    if (prefs.getBool(_prefSeen) == true) return false;
    await prefs.setBool(_prefSeen, true);
    if (!context.mounted) return false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _OnboardingContent(),
    );
    return true;
  }
}

class _OnboardingContent extends StatefulWidget {
  const _OnboardingContent();

  @override
  State<_OnboardingContent> createState() => _OnboardingContentState();
}

class _OnboardingContentState extends State<_OnboardingContent> {
  final _pageCtrl = PageController();
  final _codeCtrl = TextEditingController();
  int _page = 0;
  bool _redeeming = false;
  bool _redeemed = false;

  @override
  void dispose() {
    _pageCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _redeem() async {
    if (_redeeming || _redeemed) return;
    final l10n = AppLocalizations.of(context);
    setState(() => _redeeming = true);
    HapticFeedback.lightImpact();

    final res = await ReferralService.redeemCode(_codeCtrl.text);
    if (!mounted) return;
    setState(() {
      _redeeming = false;
      if (res == RedeemResult.success || res == RedeemResult.alreadyUsed) {
        _redeemed = true;
      }
    });

    final msg = switch (res) {
      RedeemResult.success => l10n.inviteRedeemSuccess,
      RedeemResult.invalid => l10n.inviteRedeemInvalid,
      RedeemResult.ownCode => l10n.inviteRedeemOwnCode,
      RedeemResult.alreadyUsed => l10n.inviteRedeemAlreadyUsed,
      RedeemResult.notFound => l10n.inviteRedeemNotFound,
      RedeemResult.failed => l10n.errGeneric,
    };
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  void _finish() {
    HapticFeedback.mediumImpact();
    AnalyticsService.logOnboardingCompleted(redeemedCode: _redeemed);
    Navigator.pop(context);
  }

  void _next() {
    HapticFeedback.selectionClick();
    if (_page < 2) {
      _pageCtrl.nextPage(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
      );
    } else {
      _finish();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    final slides = [
      (
        icon: Icons.bolt_rounded,
        gradient: AppColors.choiceGradient('A'),
        title: l10n.onboardingTitle1,
        body: l10n.onboardingBody1,
      ),
      (
        icon: Icons.auto_awesome_rounded,
        gradient: AppColors.choiceGradient('B'),
        title: l10n.onboardingTitle2,
        body: l10n.onboardingBody2,
      ),
      (
        icon: Icons.card_giftcard_rounded,
        gradient: const LinearGradient(colors: [AppColors.a, AppColors.b]),
        title: l10n.onboardingTitle3,
        body: l10n.onboardingBody3,
      ),
    ];

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: s.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: s.outlineVariant),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: s.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: _finish,
                  child: Text(l10n.onboardingSkip),
                ),
              ),
              SizedBox(
                height: 210,
                child: PageView.builder(
                  controller: _pageCtrl,
                  itemCount: slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, i) {
                    final slide = slides[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 68,
                          height: 68,
                          decoration: BoxDecoration(
                            gradient: slide.gradient,
                            borderRadius: BorderRadius.circular(22),
                            boxShadow: [
                              BoxShadow(
                                color: AppColors.a.withValues(alpha: 0.24),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: Icon(
                            slide.icon,
                            color: Colors.white,
                            size: 34,
                          ),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          slide.title,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 22,
                            height: 1.15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          slide.body,
                          textAlign: TextAlign.center,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: s.onSurfaceVariant,
                            fontSize: 14,
                            height: 1.38,
                          ),
                        ),
                      ],
                    );
                  },
                ),
              ),
              if (_page == 2 && !_redeemed) ...[
                const SizedBox(height: 8),
                TextField(
                  controller: _codeCtrl,
                  maxLength: 6,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    hintText: l10n.inviteRedeemHint,
                    counterText: '',
                    isDense: true,
                    suffixIcon: TextButton(
                      onPressed: _redeeming ? null : _redeem,
                      child: _redeeming
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(l10n.inviteRedeemAction),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  slides.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _page == i ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _page == i ? AppColors.a : s.outlineVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              PremiumButton(
                label: _page < 2 ? l10n.onboardingNext : l10n.onboardingStart,
                icon: _page < 2
                    ? Icons.arrow_forward_rounded
                    : Icons.play_arrow_rounded,
                enableSheen: _page == 2,
                gradient: _page == 2
                    ? const LinearGradient(colors: [AppColors.a, AppColors.b])
                    : null,
                onPressed: _next,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
