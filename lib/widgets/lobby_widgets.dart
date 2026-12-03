import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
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
          // İki zıt taraf: matematiksel olarak tam ortalanmış marka işareti
          Center(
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
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.a.withValues(alpha: 0.28),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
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
                            color: AppColors.b.withValues(alpha: 0.28),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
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
          const SizedBox(height: 26),
          Text(
            l10n.lobbyIntroHeadline,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 30,
              height: 1.1,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.8,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            l10n.lobbyIntroBody,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: s.onSurfaceVariant,
              fontSize: 15.5,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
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
          const SizedBox(height: 28),
          FilledButton.icon(
            onPressed: onCreate,
            icon: const Icon(Icons.add_rounded, size: 20),
            label: Text(l10n.createLobby),
          ),
          const SizedBox(height: 12),
          OutlinedButton.icon(
            onPressed: onJoin,
            icon: const Icon(Icons.login_rounded, size: 20),
            label: Text(l10n.joinByCode),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.only(top: 24),
              child: Center(child: CircularProgressIndicator()),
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

  const LobbyMember({
    required this.name,
    this.choice,
    required this.votedToday,
    this.isAdmin = false,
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
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 14, 18),
            decoration: BoxDecoration(
              color: s.surfaceContainerLow,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: s.outlineVariant),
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
                          Text(
                            code,
                            style: const TextStyle(
                              fontSize: 32,
                              height: 1.05,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 4,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton.filledTonal(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: code));
                        HapticFeedback.lightImpact();
                        ScaffoldMessenger.of(context)
                          ..hideCurrentSnackBar()
                          ..showSnackBar(
                            SnackBar(content: Text(l10n.lobbyCodeCopied)),
                          );
                      },
                      icon: const Icon(Icons.copy_rounded, size: 19),
                      tooltip: l10n.copyCodeTooltip,
                    ),
                    const SizedBox(width: 6),
                    IconButton.filled(
                      onPressed: onShare,
                      icon: const Icon(Icons.ios_share_rounded, size: 19),
                      tooltip: l10n.shareCodeTooltip,
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (voted > 0) ...[
            const SizedBox(height: 14),
            Container(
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
                        l10n.lobbySplitLabel,
                        style: TextStyle(
                          color: s.onSurfaceVariant,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.2,
                        ),
                      ),
                      const Spacer(),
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
          ],
          const SizedBox(height: 20),
          Row(
            children: [
              Text(
                l10n.membersLabel,
                style: TextStyle(
                  color: s.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const Spacer(),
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
          for (final m in members) ...[
            _MemberTile(member: m, onNudge: onNudge),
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
          if (!voted && onNudge != null)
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
