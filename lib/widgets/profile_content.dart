import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

String deriveTitle(double pragmatism, double risk, double individualism) {
  if (risk > 0.3 && pragmatism > 0.2) return 'Stratejik Risk Avcısı';
  if (individualism > 0.4) return 'Aykırı Bireyci';
  if (pragmatism < -0.3) return 'Saf İdealist';
  return 'Dengeli Gözlemci';
}

String _deriveSubtitle(double pragmatism, double risk, double individualism) {
  if (risk > 0.3 && pragmatism > 0.2) {
    return 'Hesaplı hamleler yapar, fırsat gördüğünde tereddüt etmez.';
  }
  if (individualism > 0.4) {
    return 'Kendi çizgisinden şaşmaz, kalabalığın tersine yürümekten çekinmez.';
  }
  if (pragmatism < -0.3) {
    return 'İlkeleri her şeyin önünde tutar, doğru bildiği yoldan ayrılmaz.';
  }
  return 'Her iki tarafı da tartar; kararların oylarınla birlikte netleşir.';
}

IconData _deriveIcon(double pragmatism, double risk, double individualism) {
  if (risk > 0.3 && pragmatism > 0.2) return Icons.trending_up_rounded;
  if (individualism > 0.4) return Icons.explore_rounded;
  if (pragmatism < -0.3) return Icons.auto_awesome_rounded;
  return Icons.balance_rounded;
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
    final brightness = Theme.of(context).brightness;
    final title = deriveTitle(pragmatism, risk, individualism);
    final subtitle = _deriveSubtitle(pragmatism, risk, individualism);
    final archetypeIcon = _deriveIcon(pragmatism, risk, individualism);

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        // Karakter Hero Kartı
        Container(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          decoration: BoxDecoration(
            color: s.surfaceContainerLow,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: s.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: AppColors.choiceGradient('A'),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: Icon(archetypeIcon, color: Colors.white, size: 22),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'KARAKTERİN',
                    style: TextStyle(
                      color: s.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 30,
                  height: 1.1,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -0.8,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: TextStyle(
                  color: s.onSurfaceVariant,
                  fontSize: 14.5,
                  height: 1.38,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(
              child: _Stat(
                icon: Icons.local_fire_department_rounded,
                accent: AppColors.a,
                value: '$streak',
                label: 'gün seri',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _Stat(
                icon: Icons.bolt_rounded,
                accent: AppColors.goldFor(brightness),
                value: '$totalScore',
                label: 'toplam puan',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // Karakter Eksenleri Kartı
        Container(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
          decoration: BoxDecoration(
            color: s.surfaceContainerLow,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: s.outlineVariant),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'KARAKTER EKSENLERİ',
                style: TextStyle(
                  color: s.onSurfaceVariant,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.4,
                ),
              ),
              const SizedBox(height: 18),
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
            ],
          ),
        ),
        const SizedBox(height: 16),
        // Görünüm / Tema Seçici
        ValueListenableBuilder<ThemeMode>(
          valueListenable: ThemeController.instance,
          builder: (context, mode, _) {
            return Container(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              decoration: BoxDecoration(
                color: s.surfaceContainerLow,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: s.outlineVariant),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'GÖRÜNÜM',
                    style: TextStyle(
                      color: s.onSurfaceVariant,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1.4,
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: SegmentedButton<ThemeMode>(
                      showSelectedIcon: false,
                      segments: const [
                        ButtonSegment(
                          value: ThemeMode.system,
                          label: Text('Sistem'),
                          icon: Icon(Icons.brightness_auto_rounded, size: 17),
                        ),
                        ButtonSegment(
                          value: ThemeMode.light,
                          label: Text('Açık'),
                          icon: Icon(Icons.light_mode_rounded, size: 17),
                        ),
                        ButtonSegment(
                          value: ThemeMode.dark,
                          label: Text('Koyu'),
                          icon: Icon(Icons.dark_mode_rounded, size: 17),
                        ),
                      ],
                      selected: {mode},
                      onSelectionChanged: (sel) {
                        if (sel.isNotEmpty) {
                          ThemeController.instance.setMode(sel.first);
                        }
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        ),
        if (onReset != null) ...[
          const SizedBox(height: 28),
          Center(
            child: TextButton.icon(
              onPressed: onReset,
              icon: const Icon(Icons.delete_outline_rounded, size: 18),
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
  final Color accent;
  final String value;
  final String label;

  const _Stat({
    required this.icon,
    required this.accent,
    required this.value,
    required this.label,
  });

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
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(height: 12),
          Text(
            value,
            style: const TextStyle(
              fontSize: 32,
              height: 1,
              fontWeight: FontWeight.w900,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              color: s.onSurfaceVariant,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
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
    final neutral = v.abs() < 0.05;
    final toRight = v >= 0;

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              left,
              style: TextStyle(
                fontSize: 14,
                fontWeight: (!neutral && !toRight)
                    ? FontWeight.w800
                    : FontWeight.w600,
                color: (!neutral && !toRight) ? s.onSurface : s.onSurfaceVariant,
              ),
            ),
            if (neutral)
              Text(
                'Dengede',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: s.onSurfaceVariant,
                ),
              ),
            Text(
              right,
              style: TextStyle(
                fontSize: 14,
                fontWeight:
                    (!neutral && toRight) ? FontWeight.w800 : FontWeight.w600,
                color: (!neutral && toRight) ? s.onSurface : s.onSurfaceVariant,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: v),
          duration: const Duration(milliseconds: 550),
          curve: Curves.easeOutCubic,
          builder: (context, animV, _) {
            final animRight = animV >= 0;
            final indicatorColor = neutral
                ? s.outline
                : (animRight ? AppColors.b : AppColors.a);
            return LayoutBuilder(
              builder: (context, c) {
                final w = c.maxWidth;
                final center = w / 2;
                final x = center + animV * (center - 11);
                final barLeft = animRight ? center : x;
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
                            color: indicatorColor,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      ),
                      Positioned(
                        left: center - 1,
                        child: Container(
                          width: 2,
                          height: 18,
                          color: s.outlineVariant,
                        ),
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
                              color: indicatorColor,
                              width: 4,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            );
          },
        ),
      ],
    );
  }
}
