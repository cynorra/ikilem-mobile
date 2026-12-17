import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';
import '../services/analytics_service.dart';
import '../theme/app_theme.dart';
import '../utils/story_share_util.dart';
import 'premium_motion.dart';
import 'story_export_card.dart';

/// Sosyal medya paylaşım & meydan okuma stüdyosu.
/// Instagram / TikTok / WhatsApp için 9:16 Story görseli, Gizli Meydan Okuma
/// modu, metin anket paylaşımı ve tek dokunuşla kopyalama sunar.
class SocialShareSheet {
  static Future<void> showDilemma(
    BuildContext context, {
    required String date,
    required String questionTitle,
    required String optionA,
    required String optionB,
    required String userChoice,
    required int percentA,
    int streak = 0,
    bool initialBlindMode = false,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _DilemmaShareSheet(
        date: date,
        questionTitle: questionTitle,
        optionA: optionA,
        optionB: optionB,
        userChoice: userChoice,
        percentA: percentA,
        streak: streak,
        initialBlindMode: initialBlindMode,
      ),
    );
  }

  static Future<void> showPersona(
    BuildContext context, {
    required String archetypeTitle,
    required String archetypeSubtitle,
    required IconData archetypeIcon,
    required int streak,
    required int totalScore,
    required double pragmatism,
    required double risk,
    required double individualism,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _PersonaShareSheet(
        archetypeTitle: archetypeTitle,
        archetypeSubtitle: archetypeSubtitle,
        archetypeIcon: archetypeIcon,
        streak: streak,
        totalScore: totalScore,
        pragmatism: pragmatism,
        risk: risk,
        individualism: individualism,
      ),
    );
  }
}

class _DilemmaShareSheet extends StatefulWidget {
  final String date;
  final String questionTitle;
  final String optionA;
  final String optionB;
  final String userChoice;
  final int percentA;
  final int streak;
  final bool initialBlindMode;

  const _DilemmaShareSheet({
    required this.date,
    required this.questionTitle,
    required this.optionA,
    required this.optionB,
    required this.userChoice,
    required this.percentA,
    required this.streak,
    this.initialBlindMode = false,
  });

  @override
  State<_DilemmaShareSheet> createState() => _DilemmaShareSheetState();
}

class _DilemmaShareSheetState extends State<_DilemmaShareSheet> {
  final GlobalKey _posterKey = GlobalKey();
  late bool _blindMode;
  bool _sharing = false;

  @override
  void initState() {
    super.initState();
    _blindMode = widget.initialBlindMode;
  }

  String _pollText(AppLocalizations l10n) => l10n.challengeTextPoll(
        title: widget.questionTitle,
        optionA: widget.optionA,
        optionB: widget.optionB,
        blind: _blindMode,
        userChoice: widget.userChoice,
        percentA: widget.percentA,
      );

  Future<void> _shareImage() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    HapticFeedback.mediumImpact();
    try {
      final l10n = AppLocalizations.of(context);
      await StoryShareUtil.captureAndShare(
        _posterKey,
        shareText: _pollText(l10n),
        addFrame: false,
        fileName: _blindMode ? 'dilemma_challenge.png' : 'dilemma_story.png',
      );
      await AnalyticsService.logStoryShared(widget.date);
      await AnalyticsService.logChallengeShared(
        format: 'story_image',
        mode: _blindMode ? 'blind' : 'result',
      );
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  Future<void> _shareTextPoll() async {
    HapticFeedback.lightImpact();
    final l10n = AppLocalizations.of(context);
    await SharePlus.instance.share(ShareParams(text: _pollText(l10n)));
    await AnalyticsService.logChallengeShared(
      format: 'text_poll',
      mode: _blindMode ? 'blind' : 'result',
    );
  }

  Future<void> _copyText() async {
    HapticFeedback.selectionClick();
    final l10n = AppLocalizations.of(context);
    await Clipboard.setData(ClipboardData(text: _pollText(l10n)));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(l10n.copiedToClipboard)));
    await AnalyticsService.logChallengeShared(
      format: 'copy',
      mode: _blindMode ? 'blind' : 'result',
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: s.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: s.outlineVariant),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.shareStudioTitle,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 10),
            SegmentedButton<bool>(
              showSelectedIcon: false,
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(l10n.shareModeResult),
                  icon: const Icon(Icons.bar_chart_rounded, size: 17),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(l10n.shareModeChallenge),
                  icon: const Icon(Icons.lock_outline_rounded, size: 17),
                ),
              ],
              selected: {_blindMode},
              onSelectionChanged: (sel) {
                if (sel.isEmpty) return;
                HapticFeedback.selectionClick();
                setState(() => _blindMode = sel.first);
              },
            ),
            const SizedBox(height: 16),
            // 9:16 canlı önizleme — ekran yüksekliğine göre uyarlanır, yatayda da
            // aksiyon butonları kaydırmadan görünür kalır.
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                      (MediaQuery.sizeOf(context).height * 0.36).clamp(180.0, 330.0),
                ),
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: RepaintBoundary(
                    key: _posterKey,
                    child: StoryExportCard(
                      date: widget.date,
                      questionTitle: widget.questionTitle,
                      optionA: widget.optionA,
                      optionB: widget.optionB,
                      userChoice: widget.userChoice,
                      percentA: widget.percentA,
                      streak: widget.streak,
                      blindMode: _blindMode,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            PremiumButton(
              label: l10n.shareAsStoryImage,
              icon: Icons.auto_awesome_rounded,
              enableSheen: true,
              loading: _sharing,
              onPressed: _shareImage,
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _shareTextPoll,
                    icon: const Icon(Icons.chat_bubble_outline_rounded, size: 18),
                    label: Text(
                      l10n.shareAsTextPoll,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 14,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                IconButton.filledTonal(
                  tooltip: l10n.copyChallengeText,
                  onPressed: _copyText,
                  icon: const Icon(Icons.copy_rounded),
                  style: IconButton.styleFrom(
                    minimumSize: const Size(50, 50),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _PersonaShareSheet extends StatefulWidget {
  final String archetypeTitle;
  final String archetypeSubtitle;
  final IconData archetypeIcon;
  final int streak;
  final int totalScore;
  final double pragmatism;
  final double risk;
  final double individualism;

  const _PersonaShareSheet({
    required this.archetypeTitle,
    required this.archetypeSubtitle,
    required this.archetypeIcon,
    required this.streak,
    required this.totalScore,
    required this.pragmatism,
    required this.risk,
    required this.individualism,
  });

  @override
  State<_PersonaShareSheet> createState() => _PersonaShareSheetState();
}

class _PersonaShareSheetState extends State<_PersonaShareSheet> {
  final GlobalKey _posterKey = GlobalKey();
  bool _sharing = false;

  Future<void> _shareImage() async {
    if (_sharing) return;
    setState(() => _sharing = true);
    HapticFeedback.mediumImpact();
    try {
      final l10n = AppLocalizations.of(context);
      await StoryShareUtil.captureAndShare(
        _posterKey,
        shareText: l10n.personaShareText(widget.archetypeTitle),
        addFrame: false,
        fileName: 'dilemma_persona.png',
      );
      await AnalyticsService.logPersonaShared(widget.archetypeTitle);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      decoration: BoxDecoration(
        color: s.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: s.outlineVariant),
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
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
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: Text(
                    l10n.sharePersonaButton,
                    style: const TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.w900,
                      letterSpacing: -0.4,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight:
                      (MediaQuery.sizeOf(context).height * 0.40).clamp(190.0, 350.0),
                ),
                child: FittedBox(
                  fit: BoxFit.contain,
                  child: RepaintBoundary(
                    key: _posterKey,
                    child: PersonaExportCard(
                      archetypeTitle: widget.archetypeTitle,
                      archetypeSubtitle: widget.archetypeSubtitle,
                      archetypeIcon: widget.archetypeIcon,
                      streak: widget.streak,
                      totalScore: widget.totalScore,
                      pragmatism: widget.pragmatism,
                      risk: widget.risk,
                      individualism: widget.individualism,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            PremiumButton(
              label: l10n.shareAsStoryImage,
              icon: Icons.ios_share_rounded,
              enableSheen: true,
              loading: _sharing,
              gradient: const LinearGradient(
                colors: [AppColors.a, AppColors.b],
              ),
              onPressed: _shareImage,
            ),
          ],
        ),
      ),
    );
  }
}
