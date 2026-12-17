import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../l10n/app_localizations.dart';
import '../services/lobby_service.dart';
import '../services/performance_monitor.dart';
import '../widgets/archive_list.dart';
import '../widgets/invite_card.dart';
import '../widgets/lobby_widgets.dart';
import '../widgets/premium_motion.dart';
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
    final l10n = AppLocalizations.of(context);
    final res = await _askDetails(
      title: l10n.createLobby,
      confirm: l10n.createAction,
      askLobbyName: true,
    );
    if (res == null) return;
    setState(() => _busy = true);
    try {
      final code = await LobbyService().createLobby(res.lobbyName, res.name);
      await _saveLobby(code, name: res.name);
    } catch (e, st) {
      PerformanceMonitor.recordNonFatal(e, st, reason: 'Create lobby');
      _toast(l10n.errLobbyCreate);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _join() async {
    final l10n = AppLocalizations.of(context);
    final res = await _askDetails(
      title: l10n.joinByCode,
      confirm: l10n.joinAction,
      askCode: true,
    );
    if (res == null) return;
    setState(() => _busy = true);
    try {
      final code = res.code.trim().toUpperCase();
      await LobbyService().joinLobby(code, res.name);
      await _saveLobby(code, name: res.name);
    } on LobbyNotFoundException {
      _toast(l10n.errLobbyNotFound);
    } catch (e, st) {
      PerformanceMonitor.recordNonFatal(e, st, reason: 'Join lobby');
      _toast(l10n.errLobbyJoin);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _leave() async {
    final code = _lobbyCode;
    if (code == null) return;
    final l10n = AppLocalizations.of(context);
    final ok = await showPremiumDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.leaveLobbyTitle),
        content: Text(l10n.leaveLobbyMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.leaveAction),
          ),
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
    return showPremiumDialog<_LobbyForm>(
      context: context,
      builder: (ctx) => _LobbyFormDialog(
        title: title,
        confirm: confirm,
        initialName: _playerName,
        askLobbyName: askLobbyName,
        askCode: askCode,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);

    if (_loading) {
      return const Scaffold(
        backgroundColor: Colors.transparent,
        body: BrandedLoader(),
      );
    }

    if (Firebase.apps.isEmpty) {
      return Scaffold(
        backgroundColor: Colors.transparent,
        appBar: AppBar(title: Text(l10n.lobbyTitle)),
        body: EmptyState(
          icon: Icons.cloud_off,
          title: l10n.offlineTitle,
          message: l10n.lobbyOfflineMessage,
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

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        title: Text(l10n.lobbyTitle),
        actions: [
          IconButton(
            icon: const Icon(Icons.person_add_alt_1_rounded),
            tooltip: l10n.inviteBannerTitle,
            onPressed: () => InviteSheet.show(context, source: 'lobby'),
          ),
        ],
      ),
      body: SafeArea(
        child: LobbyIntro(
          busy: _busy,
          onCreate: _busy ? null : _create,
          onJoin: _busy ? null : _join,
        ),
      ),
    );
  }
}

class _LobbyFormDialog extends StatefulWidget {
  final String title;
  final String confirm;
  final String initialName;
  final bool askLobbyName;
  final bool askCode;

  const _LobbyFormDialog({
    required this.title,
    required this.confirm,
    required this.initialName,
    required this.askLobbyName,
    required this.askCode,
  });

  @override
  State<_LobbyFormDialog> createState() => _LobbyFormDialogState();
}

class _LobbyFormDialogState extends State<_LobbyFormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameCtrl;
  late final TextEditingController _lobbyCtrl;
  late final TextEditingController _codeCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.initialName);
    _lobbyCtrl = TextEditingController();
    _codeCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _lobbyCtrl.dispose();
    _codeCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return AlertDialog(
      title: Text(widget.title),
      content: Form(
        key: _formKey,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (widget.askLobbyName) ...[
                TextFormField(
                  controller: _lobbyCtrl,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration: InputDecoration(labelText: l10n.lobbyNameLabel),
                  maxLength: 30,
                  textCapitalization: TextCapitalization.sentences,
                  validator: (v) => (v == null || v.trim().isEmpty)
                      ? l10n.lobbyNameError
                      : null,
                ),
                const SizedBox(height: 8),
              ],
              if (widget.askCode) ...[
                TextFormField(
                  controller: _codeCtrl,
                  autofocus: true,
                  textInputAction: TextInputAction.next,
                  decoration:
                      InputDecoration(labelText: l10n.lobbyCodeFieldLabel),
                  maxLength: 6,
                  textCapitalization: TextCapitalization.characters,
                  validator: (v) => (v == null || v.trim().length != 6)
                      ? l10n.lobbyCodeError
                      : null,
                ),
                const SizedBox(height: 8),
              ],
              TextFormField(
                controller: _nameCtrl,
                textInputAction: TextInputAction.done,
                decoration: InputDecoration(
                  labelText: l10n.displayNameLabel,
                ),
                maxLength: 20,
                textCapitalization: TextCapitalization.words,
                validator: (v) => (v == null || v.trim().isEmpty)
                    ? l10n.displayNameError
                    : null,
              ),
            ],
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.cancel),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            HapticFeedback.lightImpact();
            Navigator.pop(
              context,
              _LobbyForm(
                name: _nameCtrl.text.trim(),
                lobbyName: _lobbyCtrl.text.trim(),
                code: _codeCtrl.text.trim(),
              ),
            );
          },
          child: Text(widget.confirm),
        ),
      ],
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
