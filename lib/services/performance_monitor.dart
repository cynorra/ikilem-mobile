import 'dart:ui';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';

/// Çökme, hata izi (breadcrumb) ve UI donma / ANR riski (jank) izleyici.
class PerformanceMonitor {
  static bool _started = false;
  static int _stallCount = 0;

  /// Kare süresi bu eşiği (ms) aşarsa ANR riski / ağır jank olarak kaydedilir.
  static const int severeStallThresholdMs = 700;

  static bool get _crashlyticsReady => Firebase.apps.isNotEmpty;

  /// Global Flutter, PlatformDispatcher ve kare zamanlama izleyicilerini başlatır.
  static void start() {
    if (_started) return;
    _started = true;

    if (_crashlyticsReady) {
      FlutterError.onError = (details) {
        FlutterError.presentError(details);
        FirebaseCrashlytics.instance.recordFlutterFatalError(details);
      };

      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };
    }

    SchedulerBinding.instance.addTimingsCallback(_onFrameTimings);
  }

  static void _onFrameTimings(List<FrameTiming> timings) {
    for (final timing in timings) {
      final workMs =
          timing.buildDuration.inMilliseconds + timing.rasterDuration.inMilliseconds;
      if (workMs >= severeStallThresholdMs) {
        _stallCount++;
        final msg =
            'ANR_RISK: severe UI frame stall ${workMs}ms '
            '(build=${timing.buildDuration.inMilliseconds}ms, '
            'raster=${timing.rasterDuration.inMilliseconds}ms, '
            'count=$_stallCount)';
        debugPrint('[PerformanceMonitor] $msg');
        if (_crashlyticsReady) {
          FirebaseCrashlytics.instance.log(msg);
          if (_stallCount == 1 || _stallCount % 5 == 0) {
            FirebaseCrashlytics.instance.recordError(
              StateError(msg),
              StackTrace.current,
              reason: 'Severe UI frame stall (ANR risk)',
              fatal: false,
            );
          }
        }
      }
    }
  }

  /// Kritik kullanıcı adımlarını Crashlytics breadcrumb olarak yazar.
  static void breadcrumb(String event) {
    if (_crashlyticsReady) {
      FirebaseCrashlytics.instance.log(event);
    }
  }

  /// Ölümcül olmayan hataları Crashlytics'e bildirir.
  static Future<void> recordNonFatal(
    Object error,
    StackTrace stack, {
    String? reason,
  }) async {
    debugPrint('[PerformanceMonitor] Non-fatal ($reason): $error');
    if (_crashlyticsReady) {
      await FirebaseCrashlytics.instance.recordError(
        error,
        stack,
        reason: reason,
        fatal: false,
      );
    }
  }
}
