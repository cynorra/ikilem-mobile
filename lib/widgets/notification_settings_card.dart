import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/local_notification_service.dart';

/// Profil > Bildirimler: günlük ikilem ve akşam seri hatırlatıcısı anahtarları.
class NotificationSettingsCard extends StatefulWidget {
  const NotificationSettingsCard({super.key});

  @override
  State<NotificationSettingsCard> createState() =>
      _NotificationSettingsCardState();
}

class _NotificationSettingsCardState extends State<NotificationSettingsCard> {
  bool _daily = true;
  bool _streak = true;
  bool _systemBlocked = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final daily = await LocalNotificationService.isDailyEnabled();
      final streak = await LocalNotificationService.isStreakEnabled();
      final enabled = await LocalNotificationService.areEnabled();
      if (mounted) {
        setState(() {
          _daily = daily;
          _streak = streak;
          _systemBlocked = !enabled;
        });
      }
    } catch (_) {
      // Eklenti yoksa (test/web) varsayılanlarla göster.
    }
  }

  /// Açarken sistem izni yoksa (Android 13+) bir kez izin iste.
  Future<void> _ensurePermission() async {
    if (await LocalNotificationService.areEnabled()) return;
    final granted = await LocalNotificationService.requestPermission();
    if (mounted) setState(() => _systemBlocked = !granted);
  }

  Future<void> _toggleDaily(bool v) async {
    setState(() => _daily = v);
    if (v) await _ensurePermission();
    await LocalNotificationService.setDailyEnabled(v);
  }

  Future<void> _toggleStreak(bool v) async {
    setState(() => _streak = v);
    if (v) await _ensurePermission();
    await LocalNotificationService.setStreakEnabled(v);
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 12, 10),
      decoration: BoxDecoration(
        color: s.surfaceContainerLow,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: s.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.notifSettingsTitle,
            style: TextStyle(
              color: s.onSurfaceVariant,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 4),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.notifToggleDaily,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(l10n.notifToggleDailyDesc),
            value: _daily,
            onChanged: _toggleDaily,
          ),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(
              l10n.notifToggleStreak,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(l10n.notifToggleStreakDesc),
            value: _streak,
            onChanged: _toggleStreak,
          ),
          if (_systemBlocked && (_daily || _streak))
            Padding(
              padding: const EdgeInsets.only(right: 6, bottom: 8),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.info_outline_rounded,
                      size: 18, color: s.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      l10n.notifSystemBlocked,
                      style:
                          TextStyle(color: s.onSurfaceVariant, fontSize: 12.5),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
