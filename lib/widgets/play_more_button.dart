import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../screens/extra_play_screen.dart';
import '../services/extra_play_service.dart';
import '../theme/app_theme.dart';

/// Oy sonrası "Daha fazla ikilem oyna" girişi (kalan hak sayısını gösterir).
class PlayMoreButton extends StatefulWidget {
  const PlayMoreButton({super.key});

  @override
  State<PlayMoreButton> createState() => _PlayMoreButtonState();
}

class _PlayMoreButtonState extends State<PlayMoreButton> {
  late Future<int> _left = ExtraPlayService.remainingToday();

  Future<void> _open() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const ExtraPlayScreen()),
    );
    if (mounted) setState(() => _left = ExtraPlayService.remainingToday());
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<int>(
      future: _left,
      builder: (context, snap) {
        final left = snap.data ?? ExtraPlayService.freePerDay;
        return Material(
          color: s.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: _open,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: s.outlineVariant),
              ),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.a, AppColors.b],
                      ),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.bolt_rounded,
                        color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.playMoreTitle,
                          style: const TextStyle(
                              fontSize: 14.5, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          l10n.playMoreSubtitle(left),
                          style: TextStyle(
                              color: s.onSurfaceVariant, fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, color: s.onSurfaceVariant),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
