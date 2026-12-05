import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import 'premium_motion.dart';
import 'responsive_container.dart';

/// Lobisi olmayanlar için karşılama: kur / katıl.
class LobbyIntro extends StatelessWidget {
  final VoidCallback? onCreate;
  final VoidCallback? onJoin;
  final bool busy;

  const LobbyIntro({
    super.key,
    required this.onCreate,
    required this.onJoin,
    this.busy = false,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return ResponsiveContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
        children: [
          StaggeredEntrance(
            index: 0,
            child: Center(
              child: SizedBox(
                width: 212,
                height: 128,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned(
                      left: 0,
                      child: Container(
                        width: 122,
                        height: 122,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: AppColors.choiceGradient('A'),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.24),
                            width: 1.4,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.a.withValues(alpha: 0.34),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Text(
                          'A',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 50,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      right: 0,
                      child: Container(
                        width: 122,
                        height: 122,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          gradient: AppColors.choiceGradient('B'),
                          shape: BoxShape.circle,
                          border: Border.all(color: s.surface, width: 5),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.b.withValues(alpha: 0.34),
                              blurRadius: 24,
                              offset: const Offset(0, 10),
                            ),
                          ],
                        ),
                        child: const Text(
                          'B',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 50,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 26),
          StaggeredEntrance(
            index: 1,
            child: Text(
              l10n.lobbyIntroHeadline,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 30,
                height: 1.1,
                fontWeight: FontWeight.w900,
                letterSpacing: -0.8,
              ),
            ),
          ),
          const SizedBox(height: 12),
          StaggeredEntrance(
            index: 2,
            child: Text(
              l10n.lobbyIntroBody,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: s.onSurfaceVariant,
                fontSize: 15.5,
                height: 1.4,
              ),
            ),
          ),
          const SizedBox(height: 20),
          StaggeredEntrance(
            index: 3,
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _FeatureChip(
                  icon: Icons.vpn_key_rounded,
                  label: l10n.lobbyChipCode,
                ),
                _FeatureChip(
                  icon: Icons.bolt_rounded,
                  label: l10n.lobbyChipLive,
                ),
                _FeatureChip(
                  icon: Icons.notifications_active_outlined,
                  label: l10n.lobbyChipNudge,
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          StaggeredEntrance(
            index: 4,
            child: PremiumButton(
              label: l10n.createLobby,
              icon: Icons.add_rounded,
              enableSheen: true,
              loading: busy,
              onPressed: onCreate,
            ),
          ),
          const SizedBox(height: 12),
          StaggeredEntrance(
            index: 5,
            child: PremiumButton(
              label: l10n.joinByCode,
              icon: Icons.login_rounded,
              secondary: true,
              onPressed: busy ? null : onJoin,
            ),
          ),
        ],
      ),
    );
  }
}

class _FeatureChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _FeatureChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: s.onSurfaceVariant),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              color: s.onSurfaceVariant,
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class LobbyMember {
  final String name;
  final String? choice; // son seçim
  final bool votedToday;
  final bool isAdmin;
  final bool isMe;
  final int weekScore; // bu haftanın puanı
  final int totalScore;
  final int streak;

  const LobbyMember({
    required this.name,
    this.choice,
    required this.votedToday,
    this.isAdmin = false,
    this.isMe = false,
    this.weekScore = 0,
    this.totalScore = 0,
    this.streak = 0,
  });
}

/// Lobi odası: kod kartı + grup dağılımı + üyeler.
class LobbyRoom extends StatelessWidget {
  final String code;
  final String? lobbyName;
  final List<LobbyMember> members;
  final VoidCallback onShare;
  final void Function(String name)? onNudge;

  const LobbyRoom({
    super.key,
    required this.code,
    required this.members,
    required this.onShare,
    this.lobbyName,
    this.onNudge,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final votedMembers =
        members.where((m) => m.votedToday && m.choice != null).toList();
    final voted = votedMembers.length;
    final countA = votedMembers.where((m) => m.choice == 'A').length;
    final countB = votedMembers.where((m) => m.choice == 'B').length;
    final pctA = voted > 0 ? ((countA / voted) * 100).round() : 50;
    final pctB = 100 - pctA;

    return ResponsiveContainer(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        children: [
          StaggeredEntrance(
            index: 0,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 16, 18),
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
                  if (lobbyName != null && lobbyName!.trim().isNotEmpty) ...[
                    Text(
                      lobbyName!,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Divider(color: s.outlineVariant),
                    const SizedBox(height: 10),
                  ],
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              l10n.lobbyCodeCardLabel,
                              style: TextStyle(
                                color: s.onSurfaceVariant,
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                              ),
                            ),
                            const SizedBox(height: 4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              alignment: Alignment.centerLeft,
                              child: Text(
                                code,
                                style: const TextStyle(
                                  fontSize: 32,
                                  height: 1.05,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      PremiumIconPill(
                        icon: Icons.copy_rounded,
                        tooltip: l10n.copyCodeTooltip,
                        onPressed: () {
                          Clipboard.setData(ClipboardData(text: code));
                          ScaffoldMessenger.of(context)
                            ..hideCurrentSnackBar()
                            ..showSnackBar(
                              SnackBar(content: Text(l10n.lobbyCodeCopied)),
                            );
                        },
                      ),
                      const SizedBox(width: 8),
                      PremiumIconPill(
                        icon: Icons.ios_share_rounded,
                        tooltip: l10n.shareCodeTooltip,
                        filled: true,
                        onPressed: onShare,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (voted > 0) ...[
            const SizedBox(height: 14),
            StaggeredEntrance(
              index: 1,
              child: Container(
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
                        Expanded(
                          child: Text(
                            l10n.lobbySplitLabel,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: s.onSurfaceVariant,
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 1.2,
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(
                          '$countA A  •  $countB B',
                          style: TextStyle(
                            color: s.onSurfaceVariant,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: SizedBox(
                        height: 12,
                        child: Row(
                          children: [
                            if (countA > 0)
                              Expanded(
                                flex: countA,
                                child: Container(color: AppColors.a),
                              ),
                            if (countA > 0 && countB > 0)
                              Container(width: 2, color: s.surface),
                            if (countB > 0)
                              Expanded(
                                flex: countB,
                                child: Container(color: AppColors.b),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          '${l10n.percentFormatted(pctA)} A',
                          style: const TextStyle(
                            color: AppColors.a,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        Text(
                          '${l10n.percentFormatted(pctB)} B',
                          style: const TextStyle(
                            color: AppColors.b,
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
          if (members.length >= 2) ...[
            const SizedBox(height: 20),
            StaggeredEntrance(
              index: 1,
              child: _Leaderboard(members: members),
            ),
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: Text(
                  l10n.membersLabel,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: s.onSurfaceVariant,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                l10n.votedProgress(voted, members.length),
                style: TextStyle(
                  color: s.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < members.length; i++) ...[
            StaggeredEntrance(
              index: i + 2,
              child: _MemberTile(member: members[i], onNudge: onNudge),
            ),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _MemberTile extends StatelessWidget {
  final LobbyMember member;
  final void Function(String name)? onNudge;

  const _MemberTile({required this.member, this.onNudge});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final voted = member.votedToday && member.choice != null;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              gradient: voted ? AppColors.choiceGradient(member.choice!) : null,
              color: voted ? null : s.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Text(
              voted ? member.choice! : '?',
              style: TextStyle(
                color: voted ? Colors.white : s.onSurfaceVariant,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        member.name,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    if (member.isAdmin) ...[
                      const SizedBox(width: 6),
                      const Icon(
                        Icons.star_rounded,
                        size: 16,
                        color: AppColors.gold,
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  voted
                      ? l10n.memberPickedSide(member.choice!)
                      : l10n.memberNotVoted,
                  style: TextStyle(color: s.onSurfaceVariant, fontSize: 13),
                ),
              ],
            ),
          ),
          if (!voted && !member.isMe && onNudge != null)
            TextButton(
              onPressed: () => onNudge!(member.name),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                foregroundColor: AppColors.a,
                textStyle: const TextStyle(fontWeight: FontWeight.w800),
              ),
              child: Text(l10n.nudgeAction),
            ),
        ],
      ),
    );
  }
}

/// Haftalık skor tablosu: önce haftalık puan, eşitlikte toplam puan.
class _Leaderboard extends StatelessWidget {
  final List<LobbyMember> members;

  const _Leaderboard({required this.members});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final ranked = [...members]..sort((a, b) {
        final w = b.weekScore.compareTo(a.weekScore);
        return w != 0 ? w : b.totalScore.compareTo(a.totalScore);
      });
    final anyScore = ranked.any((m) => m.weekScore > 0 || m.totalScore > 0);
    const medals = [Color(0xFFF5B83D), Color(0xFFB0B6C0), Color(0xFFC98B5A)];

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.leaderboardTitle,
            style: TextStyle(
              color: s.onSurfaceVariant,
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 10),
          if (!anyScore)
            Text(
              l10n.leaderboardEmpty,
              style: TextStyle(color: s.onSurfaceVariant, fontSize: 13),
            )
          else
            for (int i = 0; i < ranked.length && i < 10; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 28,
                      child: i < 3
                          ? Icon(Icons.emoji_events_rounded,
                              size: 20, color: medals[i])
                          : Text(
                              '${i + 1}',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: s.onSurfaceVariant,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ranked[i].isMe ? '${ranked[i].name} ⭐' : ranked[i].name,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight:
                              ranked[i].isMe ? FontWeight.w900 : FontWeight.w700,
                        ),
                      ),
                    ),
                    // Sağ taraf (seri + puan) dar ekran/büyük yazıda küçülür, taşmaz.
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 112),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerRight,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (ranked[i].streak > 0) ...[
                              Icon(Icons.local_fire_department_rounded,
                                  size: 15,
                                  color: AppColors.goldFor(
                                      Theme.of(context).brightness)),
                              Text(
                                '${ranked[i].streak}  ',
                                style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w800),
                              ),
                            ],
                            Text(
                              l10n.leaderboardPoints(ranked[i].weekScore),
                              maxLines: 1,
                              style: const TextStyle(
                                  fontSize: 14, fontWeight: FontWeight.w900),
                            ),
                          ],
                        ),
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
