import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

String deriveTitle(double pragmatism, double risk, double individualism) {
  if (risk > 0.3 && pragmatism > 0.2) return 'Stratejik Risk Avcısı';
  if (individualism > 0.4) return 'Aykırı Bireyci';
  if (pragmatism < -0.3) return 'Saf İdealist';
  return 'Dengeli Gözlemci';
}

/// Profil ekranının görünümü (veri içermez).
class ProfileContent extends StatelessWidget {
  final int streak;
  final int totalScore;
  final double pragmatism;
  final double risk;
  final double individualism;
  final VoidCallback? onReset;

  const ProfileContent({
    super.key,
    required this.streak,
    required this.totalScore,
    required this.pragmatism,
    required this.risk,
    required this.individualism,
    this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        Text(
          'KARAKTERİN',
          style: TextStyle(
            color: s.onSurfaceVariant,
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1.4,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          deriveTitle(pragmatism, risk, individualism),
          style: const TextStyle(
            fontSize: 34,
            height: 1.1,
            fontWeight: FontWeight.w900,
            letterSpacing: -1,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Verdiğin oylara göre şekillenir.',
          style: TextStyle(color: s.onSurfaceVariant, fontSize: 15),
        ),
        const SizedBox(height: 24),
        Row(
          children: [
            Expanded(
              child: _Stat(
                icon: Icons.local_fire_department,
                value: '$streak',
                label: streak == 1 ? 'gün seri' : 'gün seri',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(
                icon: Icons.bolt,
                value: '$totalScore',
                label: 'puan',
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        _TraitBar(
          left: 'İdealist',
          right: 'Pragmatist',
          value: pragmatism,
        ),
        const SizedBox(height: 22),
        _TraitBar(
          left: 'Garantici',
          right: 'Risk alan',
          value: risk,
        ),
        const SizedBox(height: 22),
        _TraitBar(
          left: 'Toplumcu',
          right: 'Bireyci',
          value: individualism,
        ),
        if (onReset != null) ...[
          const SizedBox(height: 40),
          Center(
            child: TextButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.delete_outline, size: 18),
              label: const Text('Verilerimi sıfırla'),
              style: TextButton.styleFrom(foregroundColor: s.error),
            ),
          ),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _Stat({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.gold, size: 26),
          const SizedBox(height: 10),
          Text(
            value,
            style: const TextStyle(
              fontSize: 34,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 4),
          Text(label,
              style: TextStyle(
                  color: s.onSurfaceVariant,
                  fontSize: 13,
                  fontWeight: FontWeight.w600)),
        ],
      ),
    );
  }
}

/// Ortası sıfır olan iki uçlu eksen. value: -1.0 ile +1.0.
class _TraitBar extends StatelessWidget {
  final String left;
  final String right;
  final double value;

  const _TraitBar({
    required this.left,
    required this.right,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final v = value.clamp(-1.0, 1.0);
    final toRight = v >= 0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(left,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: toRight ? FontWeight.w500 : FontWeight.w800,
                    color: toRight ? s.onSurfaceVariant : s.onSurface)),
            Text(right,
                style: TextStyle(
                    fontSize: 14,
                    fontWeight: toRight ? FontWeight.w800 : FontWeight.w500,
                    color: toRight ? s.onSurface : s.onSurfaceVariant)),
          ],
        ),
        const SizedBox(height: 10),
        LayoutBuilder(
          builder: (context, c) {
            final w = c.maxWidth;
            final center = w / 2;
            final x = center + v * (center - 11);
            final barLeft = toRight ? center : x;
            final barWidth = (x - center).abs();
            return SizedBox(
              height: 22,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    height: 8,
                    decoration: BoxDecoration(
                      color: s.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                  Positioned(
                    left: barLeft,
                    child: Container(
                      width: barWidth,
                      height: 8,
                      decoration: BoxDecoration(
                        color: toRight ? AppColors.b : AppColors.a,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  Positioned(
                    left: center - 1,
                    child: Container(width: 2, height: 18, color: s.outline),
                  ),
                  Positioned(
                    left: x - 11,
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        color: s.surface,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: toRight ? AppColors.b : AppColors.a,
                          width: 4,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}
