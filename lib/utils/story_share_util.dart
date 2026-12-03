import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_localizations.dart';

class StoryShareUtil {
  /// GlobalKey atanmış RepaintBoundary widget'ını yakalar ve Story olarak paylaşır
  static Future<void> captureAndShare(
    GlobalKey boundaryKey, {
    String? shareText,
  }) async {
    try {
      final boundary = boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return;

      // 3.0 pixel ratio ile kristal netliğinde 1080p çıktı
      final ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) return;
      final pngBytes = byteData.buffer.asUint8List();

      final tempDir = await getTemporaryDirectory();
      final file = await File('${tempDir.path}/dilemma_today.png').create();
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
}
