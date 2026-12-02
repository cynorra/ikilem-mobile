import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/lobby_service.dart';
import 'lobby_screen.dart';

/// Lobi sekmesi: lobin yoksa kur / koda katıl, varsa lobi ekranını göster.
class LobbyHubScreen extends StatefulWidget {
  final String todayDate;

  const LobbyHubScreen({super.key, required this.todayDate});

  @override
  State<LobbyHubScreen> createState() => _LobbyHubScreenState();
}

class _LobbyHubScreenState extends State<LobbyHubScreen> {
  static const _prefLobby = 'lobby_code';
  static const _prefName = 'player_name';

  bool _loading = true;
  bool _busy = false;
  String? _lobbyCode;
  String _playerName = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    if (!mounted) return;
    setState(() {
      _lobbyCode = prefs.getString(_prefLobby);
      _playerName = prefs.getString(_prefName) ?? '';
      _loading = false;
    });
  }

  Future<void> _saveLobby(String? code, {String? name}) async {
    final prefs = await SharedPreferences.getInstance();
    if (code == null) {
      await prefs.remove(_prefLobby);
    } else {
      await prefs.setString(_prefLobby, code);
    }
    if (name != null) await prefs.setString(_prefName, name);
    if (!mounted) return;
    setState(() {
      _lobbyCode = code;
      if (name != null) _playerName = name;
    });
  }

  void _toast(String msg) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _create() async {
    final res = await _askDetails(
      title: 'Lobi kur',
      confirm: 'Kur',
      askLobbyName: true,
    );
    if (res == null) return;
    setState(() => _busy = true);
    try {
      final code = await LobbyService().createLobby(res.lobbyName, res.name);
      await _saveLobby(code, name: res.name);
    } catch (e) {
      _toast('Lobi kurulamadı. İnternetini kontrol edip tekrar dene.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join() async {
    final res = await _askDetails(
      title: 'Koda katıl',
      confirm: 'Katıl',
      askCode: true,
    );
    if (res == null) return;
    setState(() => _busy = true);
    try {
      final code = res.code.trim().toUpperCase();
      await LobbyService().joinLobby(code, res.name);
      await _saveLobby(code, name: res.name);
    } catch (e) {
      final msg = e.toString().contains('Lobi bulunamadı')
          ? 'Bu kodla bir lobi bulunamadı. Kodu kontrol et.'
          : 'Lobiye katılınamadı. İnternetini kontrol edip tekrar dene.';
      _toast(msg);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    final code = _lobbyCode;
    if (code == null) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Lobiden ayrılmak istiyor musun?'),
        content: const Text('İstersen aynı kodla tekrar katılabilirsin.'),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Vazgeç')),
          FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Ayrıl')),
        ],
      ),
    );
    if (ok != true) return;
    try {
      await LobbyService().leaveLobby(code);
    } catch (_) {
      // Sunucuya ulaşılamasa bile yerel olarak ayrıl.
    }
    await _saveLobby(null);
  }

  Future<_LobbyForm?> _askDetails({
    required String title,
    required String confirm,
    bool askLobbyName = false,
    bool askCode = false,
  }) {
    final nameCtrl = TextEditingController(text: _playerName);
    final lobbyCtrl = TextEditingController();
    final codeCtrl = TextEditingController();
    final formKey = GlobalKey<FormState>();

    return showDialog<_LobbyForm>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(title),
        content: Form(
          key: formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (askLobbyName)
                  TextFormField(
                    controller: lobbyCtrl,
                    decoration: const InputDecoration(labelText: 'Lobi adı'),
                    maxLength: 30,
                    textCapitalization: TextCapitalization.sentences,
                    validator: (v) =>
                        (v == null || v.trim().isEmpty) ? 'Bir ad yaz' : null,
                  ),
                if (askCode)
                  TextFormField(
                    controller: codeCtrl,
                    decoration: const InputDecoration(labelText: 'Lobi kodu'),
                    maxLength: 6,
                    textCapitalization: TextCapitalization.characters,
                    validator: (v) => (v == null || v.trim().length != 6)
                        ? '6 haneli kodu gir'
                        : null,
                  ),
                TextFormField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(
                      labelText: 'Arkadaşların seni nasıl görsün?'),
                  maxLength: 20,
                  textCapitalization: TextCapitalization.words,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Bir isim yaz' : null,
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Vazgeç')),
          FilledButton(
            onPressed: () {
              if (!formKey.currentState!.validate()) return;
              HapticFeedback.lightImpact();
              Navigator.pop(
                ctx,
                _LobbyForm(
                  name: nameCtrl.text.trim(),
                  lobbyName: lobbyCtrl.text.trim(),
                  code: codeCtrl.text.trim(),
                ),
              );
            },
            child: Text(confirm),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    if (Firebase.apps.isEmpty) {
      return Scaffold(
        appBar: AppBar(title: const Text('Lobi')),
        body: const Center(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Lobi için internet bağlantısı gerekiyor. Birazdan tekrar dene.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
          ),
        ),
      );
    }

    final code = _lobbyCode;
    if (code != null) {
      return LobbyScreen(
        lobbyCode: code,
        todayDate: widget.todayDate,
        onLeave: _leave,
      );
    }

    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lobi', style: TextStyle(fontWeight: FontWeight.bold)),
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            Icon(Icons.groups_rounded, size: 72, color: scheme.primary),
            const SizedBox(height: 16),
            const Text(
              'Arkadaşlarınla aynı ikilemi çöz',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              'Bir lobi kur, kodu paylaş. Kim hangi tarafı seçmiş birlikte gör.',
              textAlign: TextAlign.center,
              style: TextStyle(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 32),
            FilledButton.icon(
              onPressed: _busy ? null : _create,
              icon: const Icon(Icons.add),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Lobi kur'),
              ),
            ),
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: _busy ? null : _join,
              icon: const Icon(Icons.login),
              label: const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text('Koda katıl'),
              ),
            ),
            if (_busy)
              const Padding(
                padding: EdgeInsets.only(top: 24),
                child: Center(child: CircularProgressIndicator()),
              ),
          ],
        ),
      ),
    );
  }
}

class _LobbyForm {
  final String name;
  final String lobbyName;
  final String code;

  const _LobbyForm({
    required this.name,
    required this.lobbyName,
    required this.code,
  });
}
