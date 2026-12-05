import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';
import '../utils/trait_util.dart';

/// Oy sonrası kart: günün sonucunu kişilik gruplarına göre kırar
/// (örn. "İdealistler %62 A dedi"). Veri: RTDB `daily_counts/{date}/seg`.
class PersonaInsight extends StatelessWidget {
  final String todayDate;

  /// Bir grubun gösterilmesi için gereken en az oy sayısı.
  static const minVotes = 3;

  const PersonaInsight({super.key, required this.todayDate});

  @override
  Widget build(BuildContext context) {
    if (Firebase.apps.isEmpty) return const SizedBox.shrink();
    return StreamBuilder<DatabaseEvent>(
      stream:
          FirebaseDatabase.instance.ref('daily_counts/$todayDate/seg').onValue,
      builder: (context, snap) {
        final raw = snap.data?.snapshot.value;
        return PersonaInsightView(seg: raw is Map ? raw : const {});
      },
    );
  }
}

/// Kırılım kartının çizimi (RTDB'den bağımsız; boyut testleri için ayrıldı).
class PersonaInsightView extends StatelessWidget {
  final Map seg;

  const PersonaInsightView({super.key, required this.seg});

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    ({int a, int b}) counts(String key) {
      final m = seg[key];
      if (m is! Map) return (a: 0, b: 0);
      return (
        a: (m['count_a'] as num?)?.toInt() ?? 0,
        b: (m['count_b'] as num?)?.toInt() ?? 0,
      );
    }

    final rows = <Widget>[];
    for (final axis in TraitUtil.axes) {
      for (final key in [
        TraitUtil.negativeKey[axis]!,
        TraitUtil.positiveKey[axis]!,
      ]) {
        final c = counts(key);
        final total = c.a + c.b;
        if (total < PersonaInsight.minVotes) continue;
        final pct = ((c.a / total) * 100).round();
        rows.add(_SegRow(
          label: l10n.segmentLabel(key),
          pctA: pct,
          caption: l10n.insightPickedA(pct),
        ));
      }
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.insightTitle,
            style: TextStyle(
              color: s.onSurfaceVariant,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.8,
            ),
          ),
          const SizedBox(height: 8),
          if (rows.isEmpty)
            Text(
              l10n.insightCollecting,
              style: TextStyle(color: s.onSurfaceVariant, fontSize: 13),
            )
          else
            LayoutBuilder(
              builder: (context, c) {
                // Dar ekranda tek sütun, geniş ekranda yan yana; taşma olmaz.
                final w = c.maxWidth >= 380 ? (c.maxWidth - 18) / 2 : c.maxWidth;
                return Wrap(
                  spacing: 18,
                  runSpacing: 8,
                  children: [for (final r in rows) SizedBox(width: w, child: r)],
                );
              },
            ),
        ],
      ),
    );
  }
}

class _SegRow extends StatelessWidget {
  final String label;
  final int pctA;
  final String caption;

  const _SegRow({
    required this.label,
    required this.pctA,
    required this.caption,
  });

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                label,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            Text(
              caption,
              style: TextStyle(
                color: s.onSurfaceVariant,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        ClipRRect(
          borderRadius: BorderRadius.circular(4),
          child: SizedBox(
            width: double.infinity,
            height: 6,
            child: Row(
              children: [
                Expanded(
                  flex: pctA.clamp(1, 99),
                  child: Container(color: AppColors.a),
                ),
                Expanded(
                  flex: (100 - pctA).clamp(1, 99),
                  child: Container(color: AppColors.b),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
