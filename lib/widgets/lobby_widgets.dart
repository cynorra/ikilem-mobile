import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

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
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      children: [
        // İki zıt taraf: marka işareti
        SizedBox(
          height: 140,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                width: 124,
                height: 124,
                alignment: Alignment.center,
                decoration: const BoxDecoration(
                    color: AppColors.a, shape: BoxShape.circle),
                child: const Text('A',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 52,
                        fontWeight: FontWeight.w900)),
              ),
              Transform.translate(
                offset: const Offset(-30, 0),
                child: Container(
                  width: 124,
                  height: 124,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.b,
                    shape: BoxShape.circle,
                    border: Border.all(color: s.surface, width: 5),
                  ),
                  child: const Text('B',
                      style: TextStyle(
                          color: Colors.white,
                          fontSize: 52,
                          fontWeight: FontWeight.w900)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
        const Text(
          'Arkadaşların ne seçti?',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 30,
            height: 1.1,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Bir lobi kur, kodu paylaş. Herkes aynı ikilemi çözsün, kimin hangi tarafta olduğunu birlikte gör.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: s.onSurfaceVariant,
            fontSize: 16,
            height: 1.4,
          ),
        ),
        const SizedBox(height: 32),
        FilledButton(onPressed: onCreate, child: const Text('Lobi kur')),
        const SizedBox(height: 12),
        OutlinedButton(onPressed: onJoin, child: const Text('Koda katıl')),
        if (busy)
          const Padding(
            padding: EdgeInsets.only(top: 24),
            child: Center(child: CircularProgressIndicator()),
          ),
      ],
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

/// Lobi odası: kod kartı + üyeler.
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
    final voted = members.where((m) => m.votedToday).length;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 12, 18),
          decoration: BoxDecoration(
            color: s.surfaceContainerLow,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: s.outlineVariant),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'LOBİ KODU',
                      style: TextStyle(
                        color: s.onSurfaceVariant,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.4,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      code,
                      style: const TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 4,
                      ),
                    ),
                  ],
                ),
              ),
              IconButton.filled(
                onPressed: onShare,
                icon: const Icon(Icons.ios_share, size: 20),
                tooltip: 'Kodu paylaş',
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Row(
          children: [
            Text(
              'Üyeler',
              style: TextStyle(
                color: s.onSurfaceVariant,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
            const Spacer(),
            Text(
              '$voted / ${members.length} oy verdi',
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
    final voted = member.votedToday && member.choice != null;
    final color = voted ? AppColors.choice(member.choice!) : null;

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
              color: color ?? s.surfaceContainerHighest,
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
                            fontSize: 16, fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (member.isAdmin) ...[
                      const SizedBox(width: 6),
                      Icon(Icons.star_rounded,
                          size: 16, color: AppColors.gold),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  voted ? 'Seçimini yaptı' : 'Henüz oy vermedi',
                  style: TextStyle(color: s.onSurfaceVariant, fontSize: 13),
                ),
              ],
            ),
          ),
          if (!voted && onNudge != null)
            TextButton(
              onPressed: () => onNudge!(member.name),
              child: const Text('Dürt'),
            ),
        ],
      ),
    );
  }
}
