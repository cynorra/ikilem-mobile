import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
  bool _pressed = false;

  Future<void> _open() async {
    HapticFeedback.selectionClick();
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
        return GestureDetector(
          onTapDown: (_) => setState(() => _pressed = true),
          onTapUp: (_) => setState(() => _pressed = false),
          onTapCancel: () => setState(() => _pressed = false),
          onTap: _open,
          child: AnimatedScale(
            scale: _pressed ? 0.975 : 1.0,
            duration: const Duration(milliseconds: 110),
            curve: Curves.easeOutCubic,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: s.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: s.outlineVariant),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.a, AppColors.b],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(12),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.a.withValues(alpha: 0.24),
                          blurRadius: 10,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.bolt_rounded,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          l10n.playMoreTitle,
                          style: const TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        Text(
                          l10n.playMoreSubtitle(left),
                          style: TextStyle(
                            color: s.onSurfaceVariant,
                            fontSize: 12.5,
                          ),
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
