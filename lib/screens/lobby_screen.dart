import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

import '../widgets/archive_list.dart';
import '../widgets/lobby_widgets.dart';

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

  void _share() {
    SharePlus.instance.share(
      ShareParams(
        text:
            'Günün ikileminde taraf seç, bana katıl! İkilem lobi kodum: $lobbyCode',
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lobi'),
        actions: [
          if (onLeave != null)
            IconButton(
              icon: const Icon(Icons.logout_rounded),
              tooltip: 'Lobiden ayrıl',
              onPressed: onLeave,
            ),
        ],
      ),
      body: Firebase.apps.isEmpty
          ? const EmptyState(
              icon: Icons.cloud_off,
              title: 'Bağlanılamadı',
              message: 'Lobi için internet bağlantısı gerekiyor.',
            )
          : StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('lobbies')
                  .doc(lobbyCode)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError ||
                    !snapshot.hasData ||
                    !snapshot.data!.exists) {
                  return const EmptyState(
                    icon: Icons.search_off,
                    title: 'Lobi bulunamadı',
                    message:
                        'Bu kodla aktif bir lobi yok. Ayrılıp yeniden katılmayı dene.',
                  );
                }

                final data = snapshot.data!.data() as Map<String, dynamic>;
                final lobbyName = data['name']?.toString();
                final members =
                    (data['members'] as Map<String, dynamic>?) ?? {};

                final list = members.values.map((raw) {
                  final m = raw as Map<String, dynamic>;
                  return LobbyMember(
                    name: (m['name'] ?? 'İsimsiz').toString(),
                    choice: m['last_choice']?.toString(),
                    votedToday: m['last_vote_date'] == todayDate,
                    isAdmin: m['role'] == 'admin',
                  );
                }).toList();

                return LobbyRoom(
                  code: lobbyCode,
                  lobbyName: lobbyName,
                  members: list,
                  onShare: _share,
                  onNudge: (name) {
                    HapticFeedback.lightImpact();
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        SnackBar(content: Text('$name dürtüldü')),
                      );
                  },
                );
              },
            ),
    );
  }
}
