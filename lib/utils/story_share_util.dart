import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';
import '../theme/app_theme.dart';

class StoryShareUtil {
  /// GlobalKey atanmış RepaintBoundary widget'ını yakalar, isteğe bağlı olarak
  /// opak tema + A/B aura çerçevesi üzerine birleştirir ve Story olarak paylaşır.
  static Future<void> captureAndShare(
    GlobalKey boundaryKey, {
    String? shareText,
    Color? backgroundColor,
    bool addFrame = true,
    String fileName = 'dilemma_today.png',
  }) async {
    try {
      final ctx = boundaryKey.currentContext;
      final boundary =
          ctx?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) return;

      final bg = backgroundColor ??
          (ctx != null ? Theme.of(ctx).colorScheme.surface : const Color(0xFF0E1014));
      final isDark = bg.computeLuminance() < 0.5;

      // 3.0 pixel ratio ile kristal netliğinde çıktı
      final ui.Image raw = await boundary.toImage(pixelRatio: 3.0);
      final ui.Image output =
          addFrame ? await _composeFramedPoster(raw, bg, isDark) : raw;
      if (addFrame) raw.dispose();

      final byteData = await output.toByteData(format: ui.ImageByteFormat.png);
      output.dispose();
      if (byteData == null) return;
      final pngBytes = byteData.buffer.asUint8List();

      final tempDir = await getTemporaryDirectory();
      final file = await File('${tempDir.path}/$fileName').create();
      await file.writeAsBytes(pngBytes);

      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path)],
          text: shareText ?? AppLocalizations.current().shareStoryText,
        ),
      );
    } catch (e) {
      debugPrint('Görsel paylaşım hatası: $e');
    }
  }

  /// Şeffaf arka planlı yakalamayı opak tema yüzeyi + yumuşak A/B ortam ışığı ile
  /// çerçeveler; WhatsApp/Instagram/Galeri'de metinler her zaman okunaklı kalır.
  static Future<ui.Image> _composeFramedPoster(
    ui.Image src,
    Color bg,
    bool isDark,
  ) async {
    const pad = 48.0;
    final w = src.width + (pad * 2);
    final h = src.height + (pad * 2);
    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, w, h));

    // Opak temel yüzey
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), Paint()..color = bg);

    // Yumuşak A/B radyal aura parlaması
    final auraAlpha = isDark ? 0.14 : 0.08;
    final glowA = Paint()
      ..shader = ui.Gradient.radial(
        Offset(w * 0.12, h * 0.10),
        w * 0.85,
        [AppColors.a.withValues(alpha: auraAlpha), Colors.transparent],
      );
    final glowB = Paint()
      ..shader = ui.Gradient.radial(
        Offset(w * 0.88, h * 0.90),
        w * 0.90,
        [AppColors.b.withValues(alpha: auraAlpha), Colors.transparent],
      );
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), glowA);
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), glowB);

    // Yakalanan içerik
    canvas.drawImage(src, const Offset(pad, pad), Paint());

    final picture = recorder.endRecording();
    final out = await picture.toImage(w.round(), h.round());
    picture.dispose();
    return out;
  }
}
