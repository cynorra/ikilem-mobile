import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import 'dilemma_widgets.dart';

/// Günün canlı sonucu: Realtime Database'deki sayaçları dinler ve ResultPanel'i çizer.
class LiveResultBar extends StatelessWidget {
  final String todayDate;
  final String optionA;
  final String optionB;
  final String userChoice; // 'A' veya 'B'
  final int? predictedA;

  const LiveResultBar({
    super.key,
    required this.todayDate,
    required this.optionA,
    required this.optionB,
    required this.userChoice,
    this.predictedA,
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (Firebase.apps.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            l10n.connectForResults,
            textAlign: TextAlign.center,
          ),
        ),
      );
    }

    final query = FirebaseDatabase.instance.ref('daily_counts/$todayDate');

    return StreamBuilder<DatabaseEvent>(
      stream: query.onValue,
      builder: (context, snapshot) {
        int percentA = 50;
        int totalVotes = 0;

        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          final data =
              Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
          final countA = (data['count_a'] as num?)?.toInt() ?? 0;
          final countB = (data['count_b'] as num?)?.toInt() ?? 0;
          totalVotes = countA + countB;
          if (totalVotes > 0) {
            percentA = ((countA / totalVotes) * 100).round();
          }
        }

        return ResultPanel(
          optionA: optionA,
          optionB: optionB,
          percentA: percentA,
          totalVotes: totalVotes,
          userChoice: userChoice,
          predictedA: predictedA,
        );
      },
    );
  }
}
