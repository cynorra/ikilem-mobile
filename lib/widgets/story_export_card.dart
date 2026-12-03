import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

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
    final l10n = AppLocalizations.of(context);
    final percentB = 100 - percentA;
    final isChoiceA = userChoice == 'A';

    return Container(
      width: 360,
      height: 640, // 9:16 oran
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: const Color(0xFF0E1014),
        borderRadius: BorderRadius.circular(28),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Logo & Tarih
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                l10n.storyExportBrand,
                style: const TextStyle(
                  color: Color(0xFFF4F1EA),
                  letterSpacing: 3,
                  fontWeight: FontWeight.w900,
                  fontSize: 13,
                ),
              ),
              Text(
                date,
                style: const TextStyle(color: Color(0xFF9AA1AE), fontSize: 12),
              ),
            ],
          ),
          const Spacer(),

          // Soru
          Text(
            questionTitle,
            style: const TextStyle(
              color: Color(0xFFF4F1EA),
              fontSize: 26,
              fontWeight: FontWeight.w900,
              height: 1.2,
              letterSpacing: -0.6,
            ),
            textAlign: TextAlign.left,
          ),
          const SizedBox(height: 28),

          // Seçenek A Kutusu
          _buildStoryOptionBox(
            l10n: l10n,
            label: 'A',
            text: optionA,
            percent: percentA,
            isSelected: isChoiceA,
            color: AppColors.a,
          ),
          const SizedBox(height: 14),

          // Seçenek B Kutusu
          _buildStoryOptionBox(
            l10n: l10n,
            label: 'B',
            text: optionB,
            percent: percentB,
            isSelected: !isChoiceA,
            color: AppColors.b,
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
              child: Text(
                l10n.storyExportCta,
                style: const TextStyle(
                  color: Color(0xFFF4F1EA),
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStoryOptionBox({
    required AppLocalizations l10n,
    required String label,
    required String text,
    required int percent,
    required bool isSelected,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
      decoration: BoxDecoration(
        gradient: isSelected ? AppColors.choiceGradient(label) : null,
        color: isSelected ? null : const Color(0xFF171A21),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSelected ? Colors.white : const Color(0xFF2A2F3A),
          width: isSelected ? 2 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: isSelected ? Colors.white : color,
              shape: BoxShape.circle,
            ),
            child: Text(
              label,
              style: TextStyle(
                color: isSelected ? color : Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 13,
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
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            l10n.percentFormatted(percent),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}
