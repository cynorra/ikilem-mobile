import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';
import '../utils/streak_util.dart';
import '../utils/week_util.dart';
import '../widgets/archive_list.dart';
import '../widgets/lobby_widgets.dart';
import '../widgets/premium_motion.dart';

class LobbyScreen extends StatelessWidget {
  final String lobbyCode;
  final String todayDate;
  final VoidCallback? onLeave;

  const LobbyScreen({
    super.key,
    required this.lobbyCode,
    required this.todayDate,
    this.onLeave,
  });

  void _share(AppLocalizations l10n) {
    SharePlus.instance.share(
      ShareParams(text: l10n.lobbyShareMessage(lobbyCode)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(l10n.lobbyTitle),
        actions: [
          if (onLeave != null)
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: l10n.leaveLobbyTooltip,
              onPressed: onLeave,
            ),
        ],
      ),
      body: Firebase.apps.isEmpty
          ? EmptyState(
              icon: Icons.cloud_off,
              title: l10n.offlineTitle,
              message: l10n.lobbyOfflineMessage,
            )
          : StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('lobbies')
                  .doc(lobbyCode)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const BrandedLoader();
                }

                if (snapshot.hasError ||
                    !snapshot.hasData ||
                    !snapshot.data!.exists) {
                  return EmptyState(
                    icon: Icons.search_off,
                    title: l10n.lobbyNotFoundTitle,
                    message: l10n.lobbyNotFoundMessage,
                  );
                }

                final rawData = snapshot.data?.data();
                final data = rawData is Map<String, dynamic>
                    ? rawData
                    : <String, dynamic>{};
                final lobbyName = data['name']?.toString();
                final rawMembers = data['members'];
                final members = rawMembers is Map<String, dynamic>
                    ? rawMembers
                    : <String, dynamic>{};

                final currentUid = FirebaseAuth.instance.currentUser?.uid;
                final thisWeek = WeekUtil.weekId(todayDate);
                final list = members.entries
                    .where((e) => e.value is Map)
                    .map((entry) {
                  final m = Map<String, dynamic>.from(entry.value as Map);
                  return LobbyMember(
                    name: (m['name'] ?? l10n.unnamedMember).toString(),
                    choice: m['last_choice']?.toString(),
                    votedToday: m['last_vote_date'] == todayDate,
                    isAdmin: m['role'] == 'admin',
                    isMe: currentUid != null && entry.key == currentUid,
                    weekScore: m['week_id'] == thisWeek
                        ? (m['week_score'] as num?)?.toInt() ?? 0
                        : 0,
                    totalScore: (m['score'] as num?)?.toInt() ?? 0,
                    streak: StreakUtil.effective(
                      (m['streak'] as num?)?.toInt() ?? 0,
                      m['last_vote_date'] as String?,
                      todayDate,
                    ),
                  );
                }).toList();

                return LobbyRoom(
                  code: lobbyCode,
                  lobbyName: lobbyName,
                  members: list,
                  onShare: () => _share(l10n),
                  onNudge: (name) {
                    HapticFeedback.lightImpact();
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(content: Text(l10n.nudgedSnack(name))),
                      );
                  },
                );
              },
            ),
    );
  }
}
