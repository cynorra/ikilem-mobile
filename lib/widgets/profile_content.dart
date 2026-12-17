import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

import '../config/app_links.dart';
import '../l10n/app_localizations.dart';
import '../services/consent_service.dart';
import '../services/review_prompt_service.dart';
import '../theme/app_theme.dart';
import 'invite_card.dart';
import 'notification_settings_card.dart';
import 'premium_motion.dart';
import 'responsive_container.dart';
import 'social_share_sheet.dart';
import 'suggest_dilemma_sheet.dart';

String deriveTitle(double pragmatism, double risk, double individualism) =>
    AppLocalizations.current().archetypeTitle(pragmatism, risk, individualism);

IconData _deriveIcon(double pragmatism, double risk, double individualism) {
  if (risk > 0.3 && pragmatism > 0.2) return Icons.trending_up_rounded;
  if (individualism > 0.4) return Icons.explore_rounded;
  if (pragmatism < -0.3) return Icons.auto_awesome_rounded;
  return Icons.balance_rounded;
}

/// Profil ekranının görünümü (veri içermez).
class ProfileContent extends StatelessWidget {
  final int streak;
  final int totalScore;
  final double pragmatism;
  final double risk;
  final double individualism;
  final VoidCallback? onReset;
  final String? accountEmail;
  final VoidCallback? onLinkGoogle;
  final VoidCallback? onSignOut;

  /// Haftalık özet + rozetler (veri ProfileScreen'den gelir).
  final Widget? achievements;

  /// Bildirim ayarları kartı (eklenti gerektirir; testlerde kapatılır).
  final bool showNotificationSettings;

  const ProfileContent({
    super.key,
    required this.streak,
    required this.totalScore,
    required this.pragmatism,
    required this.risk,
    required this.individualism,
    this.onReset,
    this.accountEmail,
    this.onLinkGoogle,
    this.onSignOut,
    this.achievements,
    this.showNotificationSettings = true,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final l10n = AppLocalizations.of(context);
    final title = l10n.archetypeTitle(pragmatism, risk, individualism);
    final subtitle = l10n.archetypeSubtitle(pragmatism, risk, individualism);
    final archetypeIcon = _deriveIcon(pragmatism, risk, individualism);

    return ResponsiveContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
        children: [
          StaggeredEntrance(
            index: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
              decoration: BoxDecoration(
                color: s.surfaceContainerLow,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: s.outlineVariant),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          gradient: AppColors.choiceGradient('A'),
                          borderRadius: BorderRadius.circular(13),
                        ),
                        child: Icon(
                          archetypeIcon,
                          color: Colors.white,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          l10n.characterSection,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: s.onSurfaceVariant,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      PremiumIconPill(
                        icon: Icons.ios_share_rounded,
                        tooltip: l10n.sharePersonaButton,
                        onPressed: () => SocialShareSheet.showPersona(
                          context,
                          archetypeTitle: title,
                          archetypeSubtitle: subtitle,
                          archetypeIcon: archetypeIcon,
                          streak: streak,
                          totalScore: totalScore,
                          pragmatism: pragmatism,
                          risk: risk,
                          individualism: individualism,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 30,
                      height: 1.1,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.8,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: s.onSurfaceVariant,
                      fontSize: 14.5,
                      height: 1.38,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 14),
          StaggeredEntrance(
            index: 1,
            child: Row(
              children: [
                Expanded(
                  child: _Stat(
                    icon: Icons.local_fire_department_rounded,
                    accent: AppColors.a,
                    numericValue: streak,
                    label: l10n.dayStreakLabel,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _Stat(
                    icon: Icons.bolt_rounded,
                    accent: AppColors.goldFor(brightness),
                    numericValue: totalScore,
                    label: l10n.totalScoreLabel,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          // Karakter Eksenleri Kartı
          Container(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
            decoration: BoxDecoration(
              color: s.surfaceContainerLow,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: s.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.traitAxesSection,
                  style: TextStyle(
                    color: s.onSurfaceVariant,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 18),
                _TraitBar(
                  left: l10n.traitIdealist,
                  right: l10n.traitPragmatist,
                  balancedLabel: l10n.balancedLabel,
                  value: pragmatism,
                ),
                const SizedBox(height: 22),
                _TraitBar(
                  left: l10n.traitCautious,
                  right: l10n.traitRiskTaker,
                  balancedLabel: l10n.balancedLabel,
                  value: risk,
                ),
                const SizedBox(height: 22),
                _TraitBar(
                  left: l10n.traitCommunal,
                  right: l10n.traitIndividualist,
                  balancedLabel: l10n.balancedLabel,
                  value: individualism,
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          if (achievements != null) ...[
            achievements!,
            const SizedBox(height: 16),
          ],
          const InviteCard(analyticsSource: 'profile'),
          const SizedBox(height: 16),
          if (showNotificationSettings) ...[
            const NotificationSettingsCard(),
            const SizedBox(height: 16),
          ],
          // Görünüm / Tema Seçici
          ValueListenableBuilder<ThemeMode>(
            valueListenable: ThemeController.instance,
            builder: (context, mode, _) {
              return Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                decoration: BoxDecoration(
                  color: s.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: s.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.appearanceSection,
                      style: TextStyle(
                        color: s.onSurfaceVariant,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<ThemeMode>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: ThemeMode.system,
                            label: Text(l10n.themeSystem),
                            icon: const Icon(
                              Icons.brightness_auto_rounded,
                              size: 17,
                            ),
                          ),
                          ButtonSegment(
                            value: ThemeMode.light,
                            label: Text(l10n.themeLight),
                            icon: const Icon(
                              Icons.light_mode_rounded,
                              size: 17,
                            ),
                          ),
                          ButtonSegment(
                            value: ThemeMode.dark,
                            label: Text(l10n.themeDark),
                            icon: const Icon(Icons.dark_mode_rounded, size: 17),
                          ),
                        ],
                        selected: {mode},
                        onSelectionChanged: (sel) {
                          if (sel.isNotEmpty) {
                            ThemeController.instance.setMode(sel.first);
                          }
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          // Dil Seçici (Sistem / Türkçe / English)
          ValueListenableBuilder<Locale?>(
            valueListenable: LocaleController.instance,
            builder: (context, locale, _) {
              final selectedCode = locale?.languageCode ?? 'system';
              return Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                decoration: BoxDecoration(
                  color: s.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: s.outlineVariant),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.languageSection,
                      style: TextStyle(
                        color: s.onSurfaceVariant,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      child: SegmentedButton<String>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: 'system',
                            label: Text(l10n.langSystem),
                            icon: const Icon(Icons.language_rounded, size: 17),
                          ),
                          ButtonSegment(
                            value: 'tr',
                            label: Text(l10n.langTurkish),
                          ),
                          ButtonSegment(
                            value: 'en',
                            label: Text(l10n.langEnglish),
                          ),
                        ],
                        selected: {selectedCode},
                        onSelectionChanged: (sel) {
                          if (sel.isEmpty) return;
                          final code = sel.first;
                          LocaleController.instance.setLocale(
                            code == 'system' ? null : Locale(code),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          const SizedBox(height: 16),
          if (onLinkGoogle != null || onSignOut != null) ...[
            Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              decoration: BoxDecoration(
                color: s.surfaceContainerLow,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: s.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.accountSection,
                    style: TextStyle(
                      color: s.onSurfaceVariant,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (accountEmail != null) ...[
                    Text(
                      l10n.accountLinkedAs(accountEmail!),
                      style: TextStyle(
                        color: s.onSurface,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 12),
                    OutlinedButton.icon(
                      onPressed: onSignOut,
                      icon: const Icon(Icons.logout_rounded),
                      label: Text(l10n.signOutButton),
                    ),
                  ] else ...[
                    Text(
                      l10n.accountAnonymousInfo,
                      style: TextStyle(color: s.onSurfaceVariant, height: 1.4),
                    ),
                    const SizedBox(height: 12),
                    FilledButton.icon(
                      onPressed: onLinkGoogle,
                      icon: const Icon(Icons.account_circle_outlined),
                      label: Text(l10n.continueWithGoogle),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 16),
          ],
          // Gizlilik ve Veriler
          Container(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 8),
            decoration: BoxDecoration(
              color: s.surfaceContainerLow,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: s.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.privacySection,
                  style: TextStyle(
                    color: s.onSurfaceVariant,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.4,
                  ),
                ),
                const SizedBox(height: 4),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.lightbulb_outline_rounded),
                  title: Text(
                    l10n.suggestDilemmaTitle,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.chevron_right_rounded),
                  onTap: () => SuggestDilemmaSheet.show(context),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.star_outline_rounded),
                  title: Text(
                    l10n.rateAppLabel,
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                  trailing: const Icon(Icons.open_in_new_rounded, size: 18),
                  onTap: () => ReviewPromptService.openStoreReview(),
                ),
                _LinkTile(
                  icon: Icons.privacy_tip_outlined,
                  label: l10n.privacyPolicy,
                  url: AppLinks.privacyPolicy,
                ),
                _LinkTile(
                  icon: Icons.info_outline_rounded,
                  label: l10n.deleteAccountInfo,
                  url: AppLinks.deleteAccount,
                ),
                ValueListenableBuilder<bool>(
                  valueListenable: ConsentService.privacyOptionsRequired,
                  builder: (context, required, _) => required
                      ? ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Icon(
                            Icons.ads_click_rounded,
                            color: s.onSurfaceVariant,
                          ),
                          title: Text(
                            l10n.adPrivacyOptions,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                          onTap: ConsentService.showPrivacyOptions,
                        )
                      : const SizedBox.shrink(),
                ),
                if (onReset != null)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(Icons.delete_outline_rounded, color: s.error),
                    title: Text(
                      l10n.resetDataButton,
                      style: TextStyle(
                        color: s.error,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    onTap: onReset,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _LinkTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Uri url;

  const _LinkTile({required this.icon, required this.label, required this.url});

  Future<void> _open(BuildContext context) async {
    final failed = AppLocalizations.of(context).linkOpenFailed;
    final messenger = ScaffoldMessenger.of(context);
    var ok = false;
    try {
      ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    } catch (_) {
      ok = false;
    }
    if (!ok) messenger.showSnackBar(SnackBar(content: Text(failed)));
  }

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
      trailing: const Icon(Icons.open_in_new_rounded, size: 18),
      onTap: () => _open(context),
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final Color accent;
  final int numericValue;
  final String label;

  const _Stat({
    required this.icon,
    required this.accent,
    required this.numericValue,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(height: 12),
          TweenAnimationBuilder<int>(
            tween: IntTween(begin: 0, end: numericValue),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutCubic,
            builder: (context, val, _) => Text(
              '$val',
              style: const TextStyle(
                fontSize: 32,
                height: 1,
                fontWeight: FontWeight.w900,
                letterSpacing: -1,
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: s.onSurfaceVariant,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

/// Ortası sıfır olan iki uçlu eksen. value: -1.0 ile +1.0.
class _TraitBar extends StatelessWidget {
  final String left;
  final String right;
  final String balancedLabel;
  final double value;

  const _TraitBar({
    required this.left,
    required this.right,
    required this.balancedLabel,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final v = value.clamp(-1.0, 1.0);
    final neutral = v.abs() < 0.05;
    final toRight = v >= 0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                left,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: (!neutral && !toRight)
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: (!neutral && !toRight)
                      ? s.onSurface
                      : s.onSurfaceVariant,
                ),
              ),
            ),
            if (neutral)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Text(
                  balancedLabel,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: s.onSurfaceVariant,
                  ),
                ),
              ),
            Flexible(
              child: Text(
                right,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.end,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: (!neutral && toRight)
                      ? FontWeight.w800
                      : FontWeight.w600,
                  color: (!neutral && toRight)
                      ? s.onSurface
                      : s.onSurfaceVariant,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: v),
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeOutCubic,
          builder: (context, animV, _) {
            final animRight = animV >= 0;
            final indicatorColor = neutral
                ? s.outline
                : (animRight ? AppColors.b : AppColors.a);
            return LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth;
                final center = w / 2;
                final x = center + animV * (center - 11);
                final barLeft = animRight ? center : x;
                final barWidth = (x - center).abs();
                return SizedBox(
                  height: 22,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      Container(
                        height: 8,
                        decoration: BoxDecoration(
                          color: s.surfaceContainerHighest,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      Positioned(
                        left: barLeft,
                        child: Container(
                          width: barWidth,
                          height: 8,
                          decoration: BoxDecoration(
                            color: indicatorColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      Positioned(
                        left: center - 1,
                        child: Container(
                          width: 2,
                          height: 18,
                          color: s.outlineVariant,
                        ),
                      ),
                      Positioned(
                        left: x - 11,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: s.surface,
                            shape: BoxShape.circle,
                            border: Border.all(color: indicatorColor, width: 4),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
