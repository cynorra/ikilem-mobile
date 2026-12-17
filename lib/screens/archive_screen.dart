import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../widgets/archive_list.dart';
import '../widgets/premium_motion.dart';
import '../widgets/suggest_dilemma_sheet.dart';

class ArchiveScreen extends StatelessWidget {
  const ArchiveScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final uid = Firebase.apps.isEmpty
        ? null
        : FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(l10n.archiveTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.lightbulb_outline_rounded),
            tooltip: l10n.suggestDilemmaTitle,
            onPressed: () => SuggestDilemmaSheet.show(context),
          ),
        ],
      ),
      body: uid == null
          ? EmptyState(
              icon: Icons.history,
              title: l10n.archiveEmptyTitle,
              message: l10n.archiveEmptyMessage,
            )
          : StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('user_history')
                  .doc(uid)
                  .collection('votes')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const BrandedLoader();
                }

                if (snapshot.hasError) {
                  return EmptyState(
                    icon: Icons.cloud_off,
                    title: l10n.archiveErrorTitle,
                    message: l10n.archiveErrorMessage,
                  );
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return EmptyState(
                    icon: Icons.history,
                    title: l10n.archiveEmptyTitle,
                    message: l10n.archiveEmptyMessage,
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
