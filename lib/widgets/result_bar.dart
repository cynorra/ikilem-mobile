import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

class LiveResultBar extends StatelessWidget {
  final String todayDate;
  final String optionA;
  final String optionB;
  final String userChoice; // 'A' veya 'B'

  const LiveResultBar({
    super.key,
    required this.todayDate,
    required this.optionA,
    required this.optionB,
    required this.userChoice,
  });

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) {
      return _buildBar(context, percentA: 62, percentB: 38, totalVotes: 1248);
    }

    final query = FirebaseDatabase.instance.ref('daily_counts/$todayDate');

    return StreamBuilder<DatabaseEvent>(
      stream: query.onValue,
      builder: (context, snapshot) {
        int percentA = 50;
        int percentB = 50;
        int totalVotes = 0;

        if (snapshot.hasData && snapshot.data!.snapshot.value != null) {
          final data =
              Map<String, dynamic>.from(snapshot.data!.snapshot.value as Map);
          final countA = (data['count_a'] as num?)?.toInt() ?? 0;
          final countB = (data['count_b'] as num?)?.toInt() ?? 0;
          totalVotes = countA + countB;

          if (totalVotes > 0) {
            percentA = ((countA / totalVotes) * 100).round();
            percentB = 100 - percentA;
          }
        }

        return _buildBar(
          context,
          percentA: percentA,
          percentB: percentB,
          totalVotes: totalVotes,
        );
      },
    );
  }

  Widget _buildBar(
    BuildContext context, {
    required int percentA,
    required int percentB,
    required int totalVotes,
  }) {
    return Column(
      children: [
        // Yüzde Göstergeleri
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '%$percentA A',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: userChoice == 'A' ? Colors.blueAccent : Colors.grey,
              ),
            ),
            Text(
              '$totalVotes oy',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            Text(
              '%$percentB B',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: userChoice == 'B'
                    ? Colors.deepPurpleAccent
                    : Colors.grey,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),

        // Çift Renkli Animasyonlu Bar
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            height: 28,
            child: LayoutBuilder(
              builder: (context, constraints) {
                return Row(
                  children: [
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 500),
                      curve: Curves.easeOutCubic,
                      width: constraints.maxWidth * (percentA / 100),
                      color: Colors.blueAccent,
                    ),
                    Expanded(
                      child: Container(color: Colors.deepPurpleAccent),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
