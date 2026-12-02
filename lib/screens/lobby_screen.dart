import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Lobi: $lobbyCode',
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: [
          if (onLeave != null)
            IconButton(
              icon: const Icon(Icons.logout),
              tooltip: 'Lobiden ayrıl',
              onPressed: onLeave,
            ),
          IconButton(
            icon: const Icon(Icons.share),
            tooltip: 'Davet Kodunu Paylaş',
            onPressed: () {
              SharePlus.instance.share(
                ShareParams(
                  text:
                      'Günün ikileminde durumlar karışık! Lobime katıl, tarafını seç: Kod: $lobbyCode',
                ),
              );
            },
          ),
        ],
      ),
      body: Firebase.apps.isEmpty
          ? const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Lobi özelliği için Firebase yapılandırması (flutterfire configure) gereklidir.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.grey),
                ),
              ),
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

          if (!snapshot.hasData || !snapshot.data!.exists) {
            return const Center(
              child: Text(
                'Bu kodla aktif bir lobi bulunamadı.',
                style: TextStyle(color: Colors.grey),
              ),
            );
          }

          final data = snapshot.data!.data() as Map<String, dynamic>;
          final members = (data['members'] as Map<String, dynamic>?) ?? {};
          final memberList = members.entries.toList();

          return ListView.separated(
            padding: const EdgeInsets.all(16),
            itemCount: memberList.length,
            separatorBuilder: (_, _) => const Divider(),
            itemBuilder: (context, index) {
              final member = memberList[index].value as Map<String, dynamic>;
              final name = (member['name'] ?? 'İsimsiz').toString();
              final lastVoteDate = member['last_vote_date'];
              final hasVotedToday = lastVoteDate == todayDate;
              final choice = (member['last_choice'] ?? '?').toString();

              return ListTile(
                leading: CircleAvatar(
                  backgroundColor: hasVotedToday
                      ? (choice == 'A'
                          ? Colors.blueAccent
                          : Colors.deepPurpleAccent)
                      : Colors.grey.shade300,
                  child: Text(
                    hasVotedToday ? choice : '?',
                    style: const TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                title: Text(
                  name,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                subtitle: Text(
                  hasVotedToday ? 'Günün seçimini yaptı' : 'Henüz oy vermedi',
                  style: TextStyle(
                    color: hasVotedToday ? Colors.green : Colors.grey,
                    fontSize: 12,
                  ),
                ),
                trailing: !hasVotedToday
                    ? OutlinedButton(
                        onPressed: () {
                          HapticFeedback.lightImpact();
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('$name dürtüldü! 🔔')),
                          );
                        },
                        child: const Text(
                          'Dürt',
                          style: TextStyle(fontSize: 12),
                        ),
                      )
                    : null,
              );
            },
          );
        },
      ),
    );
  }
}
