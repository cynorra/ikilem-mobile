import 'package:flutter/material.dart';

class StoryExportCard extends StatelessWidget {
  final String date;
  final String questionTitle;
  final String optionA;
  final String optionB;
  final String userChoice; // 'A' veya 'B'
  final int percentA;

  const StoryExportCard({
    super.key,
    required this.date,
    required this.questionTitle,
    required this.optionA,
    required this.optionB,
    required this.userChoice,
    required this.percentA,
  });

  @override
  Widget build(BuildContext context) {
    final percentB = 100 - percentA;
    final isChoiceA = userChoice == 'A';

    return Container(
      width: 360,
      height: 640, // 9:16 oran
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F172A), Color(0xFF1E1B4B)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Logo & Tarih
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'İKİLEM',
                style: TextStyle(
                  color: Colors.white70,
                  letterSpacing: 3,
                  fontWeight: FontWeight.bold,
                  fontSize: 13,
                ),
              ),
              Text(
                date,
                style: const TextStyle(color: Colors.white38, fontSize: 12),
              ),
            ],
          ),
          const Spacer(),

          // Soru
          Text(
            questionTitle,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
              height: 1.3,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 36),

          // Seçenek A Kutusu
          _buildStoryOptionBox(
            label: 'A',
            text: optionA,
            percent: percentA,
            isSelected: isChoiceA,
            color: Colors.cyanAccent,
          ),
          const SizedBox(height: 14),

          // Seçenek B Kutusu
          _buildStoryOptionBox(
            label: 'B',
            text: optionB,
            percent: percentB,
            isSelected: !isChoiceA,
            color: Colors.purpleAccent,
          ),

          const Spacer(),

          // Alt Çağrı Metni (CTA)
          Center(
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'Sen hangi taraftasın? 📲 İkilem App',
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoryOptionBox({
    required String label,
    required String text,
    required int percent,
    required bool isSelected,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
      decoration: BoxDecoration(
        color: isSelected
            ? color.withValues(alpha: 0.15)
            : Colors.white.withValues(alpha: 0.04),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isSelected ? color : Colors.white12,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          CircleAvatar(
            radius: 14,
            backgroundColor: isSelected ? color : Colors.white24,
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? Colors.black : Colors.white,
                fontWeight: FontWeight.bold,
                fontSize: 12,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
          Text(
            '%$percent',
            style: TextStyle(
              color: isSelected ? color : Colors.white38,
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
