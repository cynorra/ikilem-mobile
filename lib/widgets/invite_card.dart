import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';
import '../services/analytics_service.dart';
import '../services/referral_service.dart';
import '../theme/app_theme.dart';
import 'premium_motion.dart';

/// Arkadaşını Davet Et & Referans Ödül Kartı.
/// Profil ekranında doğrudan gömülü olarak veya [InviteSheet.show] ile
/// modal bottom sheet olarak açılabilir.
class InviteCard extends StatefulWidget {
  final String analyticsSource;
  final bool embedded;

  const InviteCard({
    super.key,
    this.analyticsSource = 'profile',
    this.embedded = true,
  });

  @override
  State<InviteCard> createState() => _InviteCardState();
}

class _InviteCardState extends State<InviteCard> {
  final _codeCtrl = TextEditingController();
  InviteStatus? _status;
  bool _redeeming = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    final status = await ReferralService.getInviteStatus();
    if (mounted) setState(() => _status = status);
  }

  Future<void> _shareInvite() async {
    final code = _status?.code;
    if (code == null) return;
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context);
    await SharePlus.instance.share(
      ShareParams(text: l10n.inviteShareMessage(code)),
    );
    await AnalyticsService.logInviteShared(source: widget.analyticsSource);
  }

  Future<void> _copyCode() async {
    final code = _status?.code;
    if (code == null) return;
    HapticFeedback.selectionClick();
    final l10n = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: code));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.inviteCodeCopied)));
  }

  Future<void> _redeem() async {
    if (_redeeming) return;
    final raw = _codeCtrl.text;
    final l10n = AppLocalizations.of(context);
    setState(() => _redeeming = true);
    HapticFeedback.lightImpact();

    final result = await ReferralService.redeemCode(raw);
    if (!mounted) return;
    setState(() => _redeeming = false);

    final msg = switch (result) {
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

    if (result == RedeemResult.success || result == RedeemResult.alreadyUsed) {
      _codeCtrl.clear();
      _load();
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final brightness = Theme.of(context).brightness;
    final l10n = AppLocalizations.of(context);
    final status = _status;
    final invited = status?.invitedCount ?? 0;
    final progress = (invited / 5).clamp(0.0, 1.0);

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [AppColors.a, AppColors.b],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(13),
              ),
              child: const Icon(
                Icons.card_giftcard_rounded,
                color: Colors.white,
                size: 21,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.inviteSection,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: s.onSurfaceVariant,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.gold.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      l10n.inviteRewardBadge,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: AppColors.goldFor(brightness),
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Text(
          l10n.inviteHeadline,
          style: const TextStyle(
            fontSize: 19,
            height: 1.18,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          l10n.inviteSubtitle,
          style: TextStyle(
            color: s.onSurfaceVariant,
            fontSize: 13.5,
            height: 1.38,
          ),
        ),
        const SizedBox(height: 14),
        // Kişisel davet kodu kutusu
        Container(
          padding: const EdgeInsets.fromLTRB(16, 12, 10, 12),
          decoration: BoxDecoration(
            color: s.surface,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: s.outlineVariant),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.yourInviteCode,
                      style: TextStyle(
                        color: s.onSurfaceVariant,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      status?.code ?? '······',
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filledTonal(
                tooltip: l10n.inviteCopyButton,
                onPressed: status == null ? null : _copyCode,
                icon: const Icon(Icons.copy_rounded, size: 19),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        PremiumButton(
          label: l10n.inviteShareButton,
          icon: Icons.share_rounded,
          enableSheen: true,
          gradient: const LinearGradient(
            colors: [AppColors.a, AppColors.b],
          ),
          onPressed: status == null ? null : _shareInvite,
        ),
        const SizedBox(height: 14),
        // Davet ilerleme çubuğu
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              child: Text(
                l10n.inviteStatsCount(invited),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: s.onSurfaceVariant,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${invited.clamp(0, 5)}/5',
              style: TextStyle(
                color: AppColors.goldFor(brightness),
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 6,
            backgroundColor: s.surfaceContainerHighest,
            valueColor: AlwaysStoppedAnimation(AppColors.goldFor(brightness)),
          ),
        ),
        // Arkadaş kodu kullanma alanı (henüz kullanılmadıysa)
        if (status != null && !status.hasRedeemed) ...[
          const SizedBox(height: 16),
          Divider(color: s.outlineVariant, height: 1),
          const SizedBox(height: 14),
          Text(
            l10n.inviteRedeemTitle,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _codeCtrl,
            maxLength: 6,
            textCapitalization: TextCapitalization.characters,
            decoration: InputDecoration(
              hintText: l10n.inviteRedeemHint,
              counterText: '',
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
            ),
          ),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _redeeming ? null : _redeem,
            style: FilledButton.styleFrom(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 13,
              ),
            ),
            child: _redeeming
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : Text(
                    l10n.inviteRedeemAction,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
          ),
        ],
      ],
    );

    if (!widget.embedded) return content;

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 18, 18, 18),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: s.outlineVariant),
      ),
      child: content,
    );
  }
}

/// Herhangi bir ekrandan (Bugün / Lobi) tek dokunuşla açılabilen Davet Et sheet'i.
class InviteSheet {
  static Future<void> show(
    BuildContext context, {
    required String source,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        final s = Theme.of(ctx).colorScheme;
        return Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(ctx).viewInsets.bottom,
          ),
          child: Container(
            decoration: BoxDecoration(
              color: s.surface,
              borderRadius: const BorderRadius.vertical(
                top: Radius.circular(28),
              ),
              border: Border.all(color: s.outlineVariant),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: s.outlineVariant,
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const SizedBox(height: 16),
                  InviteCard(analyticsSource: source, embedded: false),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
