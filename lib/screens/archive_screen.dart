import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../widgets/archive_list.dart';

class ArchiveScreen extends StatelessWidget {
  const ArchiveScreen({super.key});

  static const _emptyTitle = 'Henüz bir kararın yok';
  static const _emptyMessage =
      'Her gün oy verdikçe geçmiş kararların burada birikir.';

  @override
  Widget build(BuildContext context) {
    final uid = Firebase.apps.isEmpty
        ? null
        : FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Arşiv')),
      body: uid == null
          ? const EmptyState(
              icon: Icons.history,
              title: _emptyTitle,
              message: _emptyMessage,
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('user_history')
                  .doc(uid)
                  .collection('votes')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return const EmptyState(
                    icon: Icons.cloud_off,
                    title: 'Arşiv yüklenemedi',
                    message: 'İnternetini kontrol edip tekrar dene.',
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const EmptyState(
                    icon: Icons.history,
                    title: _emptyTitle,
                    message: _emptyMessage,
                  );
                }

                final docs = [...snapshot.data!.docs]
                  ..sort((a, b) => b.id.compareTo(a.id));

                final items = docs.take(30).map((d) {
                  final v = d.data() as Map<String, dynamic>;
                  return ArchiveItem(
                    date: d.id,
                    choice: (v['choice'] ?? 'A').toString(),
                    predictedA: v['predicted_percentage_a'] as num?,
                    score: v['earned_score'] as num?,
                  );
                }).toList();

                return ArchiveList(items: items);
              },
            ),
    );
  }
}
