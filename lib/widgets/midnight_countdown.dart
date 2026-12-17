import 'dart:async';

import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';

/// Bir sonraki günlük ikileme (gece yarısı) kalan süreyi canlı olarak gösterir.
class MidnightCountdown extends StatefulWidget {
  /// Testlerde sabit bir zaman vermek için opsiyonel saat fonksiyonu.
  final DateTime Function()? nowProvider;

  /// Testlerde periyodik timer'ı kapatmak için.
  final bool liveTick;

  const MidnightCountdown({
    super.key,
    this.nowProvider,
    this.liveTick = true,
  });

  /// Verilen andan gece yarısına (ertesi gün 00:00:00) kalan süreyi `HH:MM:SS` biçimlendirir.
  static String formatUntilMidnight(DateTime now) {
    final nextMidnight = DateTime(now.year, now.month, now.day + 1);
    final diff = nextMidnight.difference(now);
    final totalSecs = diff.inSeconds.clamp(0, 86400);
    final h = (totalSecs ~/ 3600).toString().padLeft(2, '0');
    final m = ((totalSecs % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (totalSecs % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  @override
  State<MidnightCountdown> createState() => _MidnightCountdownState();
}

class _MidnightCountdownState extends State<MidnightCountdown> {
  Timer? _timer;
  late String _formatted;

  DateTime _now() => widget.nowProvider?.call() ?? DateTime.now();

  @override
  void initState() {
    super.initState();
    _formatted = MidnightCountdown.formatUntilMidnight(_now());
    if (widget.liveTick) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        final next = MidnightCountdown.formatUntilMidnight(_now());
        if (next != _formatted) setState(() => _formatted = next);
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule_rounded, size: 14, color: s.onSurfaceVariant),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              l10n.nextDilemmaCountdown(_formatted),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: s.onSurfaceVariant,
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
