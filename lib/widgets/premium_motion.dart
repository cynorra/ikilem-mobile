import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_theme.dart';

/// 2027+ yumuşak ortam ışığı (A/B dual aura) arka planı.
/// Performans dostu, düşük opaklıklı, nefes alan radyal ışık katmanı.
class AmbientDilemmaBackdrop extends StatefulWidget {
  final Widget child;

  const AmbientDilemmaBackdrop({super.key, required this.child});

  @override
  State<AmbientDilemmaBackdrop> createState() => _AmbientDilemmaBackdropState();
}

class _AmbientDilemmaBackdropState extends State<AmbientDilemmaBackdrop>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final alphaA = isDark ? 0.11 : 0.065;
    final alphaB = isDark ? 0.12 : 0.065;

    return Stack(
      fit: StackFit.expand,
      children: [
        IgnorePointer(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (context, _) {
              final t = _ctrl.value;
              final dx = math.sin(t * math.pi) * 0.12;
              final dy = math.cos(t * math.pi) * 0.08;
              return DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(-0.85 + dx, -0.85 + dy),
                    radius: 1.15,
                    colors: [
                      AppColors.a.withValues(alpha: alphaA),
                      Colors.transparent,
                    ],
                  ),
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment(0.85 - dx, 0.90 - dy),
                      radius: 1.2,
                      colors: [
                        AppColors.b.withValues(alpha: alphaB),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
        widget.child,
      ],
    );
  }
}

/// Yaylı (spring) basma tepkili, ışık yansımalı 2027+ premium buton.
class PremiumButton extends StatefulWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final bool loading;
  final bool secondary;
  final Gradient? gradient;
  final bool enableSheen;

  const PremiumButton({
    super.key,
    required this.label,
    this.icon,
    this.onPressed,
    this.loading = false,
    this.secondary = false,
    this.gradient,
    this.enableSheen = false,
  });

  @override
  State<PremiumButton> createState() => _PremiumButtonState();
}

class _PremiumButtonState extends State<PremiumButton>
    with SingleTickerProviderStateMixin {
  bool _pressed = false;
  AnimationController? _sheenCtrl;

  @override
  void initState() {
    super.initState();
    if (widget.enableSheen) {
      _sheenCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2800),
      )..repeat();
    }
  }

  @override
  void didUpdateWidget(covariant PremiumButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enableSheen && _sheenCtrl == null) {
      _sheenCtrl = AnimationController(
        vsync: this,
        duration: const Duration(milliseconds: 2800),
      )..repeat();
    } else if (!widget.enableSheen && _sheenCtrl != null) {
      _sheenCtrl?.dispose();
      _sheenCtrl = null;
    }
  }

  @override
  void dispose() {
    _sheenCtrl?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null && !widget.loading;
    final fg = widget.secondary
        ? s.onSurface
        : (widget.gradient != null ? Colors.white : s.onPrimary);

    return GestureDetector(
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onTap: enabled
          ? () {
              HapticFeedback.lightImpact();
              widget.onPressed?.call();
            }
          : null,
      child: AnimatedScale(
        scale: _pressed ? 0.968 : 1.0,
        duration: const Duration(milliseconds: 120),
        curve: Curves.easeOutCubic,
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 180),
          opacity: enabled ? 1.0 : 0.62,
          child: Container(
            height: 56,
            decoration: BoxDecoration(
              gradient: widget.secondary ? null : widget.gradient,
              color: widget.secondary
                  ? s.surfaceContainerLow
                  : (widget.gradient == null ? s.primary : null),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: widget.secondary
                    ? s.outlineVariant
                    : Colors.white.withValues(alpha: 0.16),
                width: widget.secondary ? 1.4 : 1.0,
              ),
              boxShadow: widget.secondary
                  ? [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : [
                      BoxShadow(
                        color: (widget.gradient != null
                                ? AppColors.a
                                : s.primary)
                            .withValues(alpha: _pressed ? 0.12 : 0.24),
                        blurRadius: _pressed ? 8 : 18,
                        offset: Offset(0, _pressed ? 2 : 7),
                      ),
                    ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(17),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Üst ince parlaklık (specular rim)
                  if (!widget.secondary)
                    Positioned(
                      top: 0,
                      left: 16,
                      right: 16,
                      child: Container(
                        height: 1.2,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            colors: [
                              Colors.white.withValues(alpha: 0.0),
                              Colors.white.withValues(alpha: 0.28),
                              Colors.white.withValues(alpha: 0.0),
                            ],
                          ),
                        ),
                      ),
                    ),
                  // Opsiyonel yumuşak ışık geçişi (sheen)
                  if (_sheenCtrl != null && enabled)
                    Positioned.fill(
                      child: IgnorePointer(
                        child: AnimatedBuilder(
                          animation: _sheenCtrl!,
                          builder: (context, _) {
                            final x = -1.6 + (_sheenCtrl!.value * 3.2);
                            return FractionallySizedBox(
                              widthFactor: 0.45,
                              alignment: Alignment(x, 0),
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    colors: [
                                      Colors.white.withValues(alpha: 0.0),
                                      Colors.white.withValues(alpha: 0.14),
                                      Colors.white.withValues(alpha: 0.0),
                                    ],
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                  // İçerik
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      child: widget.loading
                          ? SizedBox(
                              key: const ValueKey('loading'),
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.5,
                                color: fg,
                              ),
                            )
                          : Row(
                              key: const ValueKey('label'),
                              mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                if (widget.icon != null) ...[
                                  Icon(widget.icon, size: 19, color: fg),
                                  const SizedBox(width: 8),
                                ],
                                Flexible(
                                  child: Text(
                                    widget.label,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: fg,
                                      fontSize: 16,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: -0.2,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Yaylı basma tepkili yuvarlak ikon butonu.
class PremiumIconPill extends StatefulWidget {
  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final bool filled;

  const PremiumIconPill({
    super.key,
    required this.icon,
    required this.tooltip,
    this.onPressed,
    this.filled = false,
  });

  @override
  State<PremiumIconPill> createState() => _PremiumIconPillState();
}

class _PremiumIconPillState extends State<PremiumIconPill> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final bg = widget.filled ? s.primary : s.surfaceContainerHigh;
    final fg = widget.filled ? s.onPrimary : s.onSurface;

    return Tooltip(
      message: widget.tooltip,
      child: GestureDetector(
        onTapDown:
            widget.onPressed != null ? (_) => setState(() => _pressed = true) : null,
        onTapUp:
            widget.onPressed != null ? (_) => setState(() => _pressed = false) : null,
        onTapCancel:
            widget.onPressed != null ? () => setState(() => _pressed = false) : null,
        onTap: widget.onPressed != null
            ? () {
                HapticFeedback.selectionClick();
                widget.onPressed!();
              }
            : null,
        child: AnimatedScale(
          scale: _pressed ? 0.90 : 1.0,
          duration: const Duration(milliseconds: 110),
          curve: Curves.easeOutCubic,
          child: Container(
            width: 40,
            height: 40,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: bg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: widget.filled
                    ? Colors.white.withValues(alpha: 0.12)
                    : s.outlineVariant,
              ),
            ),
            child: Icon(widget.icon, size: 19, color: fg),
          ),
        ),
      ),
    );
  }
}

/// Kademeli (staggered) yumuşak giriş animasyonu.
class StaggeredEntrance extends StatelessWidget {
  final int index;
  final Widget child;
  final Duration baseDelay;

  const StaggeredEntrance({
    super.key,
    required this.index,
    required this.child,
    this.baseDelay = const Duration(milliseconds: 45),
  });

  @override
  Widget build(BuildContext context) {
    final capped = index.clamp(0, 8);
    final totalMs = 340 + (capped * baseDelay.inMilliseconds);

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: totalMs),
      curve: Curves.easeOutCubic,
      builder: (context, t, child) {
        final offsetY = (1 - t) * 16;
        final scale = 0.985 + (0.015 * t);
        return Opacity(
          opacity: t.clamp(0.0, 1.0),
          child: Transform.translate(
            offset: Offset(0, offsetY),
            child: Transform.scale(
              scale: scale,
              child: child,
            ),
          ),
        );
      },
      child: child,
    );
  }
}

/// A/B markalı, yumuşak nefes alan yükleme göstergesi.
class BrandedLoader extends StatefulWidget {
  const BrandedLoader({super.key});

  @override
  State<BrandedLoader> createState() => _BrandedLoaderState();
}

class _BrandedLoaderState extends State<BrandedLoader>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = Curves.easeInOutCubic.transform(_ctrl.value);
          final spread = 10 + (t * 8);
          return SizedBox(
            width: 72,
            height: 36,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Transform.translate(
                  offset: Offset(-spread, 0),
                  child: Transform.scale(
                    scale: 0.88 + (0.22 * t),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        gradient: AppColors.choiceGradient('A'),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.a.withValues(alpha: 0.35),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Transform.translate(
                  offset: Offset(spread, 0),
                  child: Transform.scale(
                    scale: 1.10 - (0.22 * t),
                    child: Container(
                      width: 24,
                      height: 24,
                      decoration: BoxDecoration(
                        gradient: AppColors.choiceGradient('B'),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.b.withValues(alpha: 0.35),
                            blurRadius: 12,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Yaylı (scale + blur backdrop) 2027+ dialog geçişi.
Future<T?> showPremiumDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
    barrierColor: Colors.black.withValues(alpha: 0.45),
    transitionDuration: const Duration(milliseconds: 260),
    pageBuilder: (ctx, animation, secondaryAnimation) => builder(ctx),
    transitionBuilder: (ctx, animation, secondaryAnimation, child) {
      final curved = CurvedAnimation(
        parent: animation,
        curve: Curves.easeOutBack,
        reverseCurve: Curves.easeInCubic,
      );
      final sigma = (6 * animation.value).clamp(0.0, 6.0);
      final content = FadeTransition(
        opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.90, end: 1.0).animate(curved),
          child: child,
        ),
      );
      if (sigma < 0.05) return content;
      return BackdropFilter(
        filter: ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
        child: content,
      );
    },
  );
}
