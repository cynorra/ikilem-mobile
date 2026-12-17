import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../l10n/app_localizations.dart';
import '../services/analytics_service.dart';
import '../theme/app_theme.dart';
import 'premium_motion.dart';
import 'social_share_sheet.dart';

/// Kullanıcının kendi ikilemini önerip (Firestore `user_submissions`)
/// anında 9:16 Meydan Okuma Story kartı / WhatsApp anketi olarak paylaşabildiği sheet.
class SuggestDilemmaSheet {
  static Future<void> show(BuildContext context) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _SuggestDilemmaContent(),
    );
  }
}

class _SuggestDilemmaContent extends StatefulWidget {
  const _SuggestDilemmaContent();

  @override
  State<_SuggestDilemmaContent> createState() => _SuggestDilemmaContentState();
}

class _SuggestDilemmaContentState extends State<_SuggestDilemmaContent> {
  final _titleCtrl = TextEditingController();
  final _aCtrl = TextEditingController();
  final _bCtrl = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _titleCtrl.dispose();
    _aCtrl.dispose();
    _bCtrl.dispose();
    super.dispose();
  }

  bool get _isValid =>
      _titleCtrl.text.trim().length >= 6 &&
      _aCtrl.text.trim().isNotEmpty &&
      _bCtrl.text.trim().isNotEmpty;

  Future<void> _submit({required bool saveToBackend}) async {
    final l10n = AppLocalizations.of(context);
    if (!_isValid) {
      HapticFeedback.vibrate();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.suggestValidationError)));
      return;
    }

    final title = _titleCtrl.text.trim();
    final optionA = _aCtrl.text.trim();
    final optionB = _bCtrl.text.trim();

    if (saveToBackend) {
      setState(() => _submitting = true);
      HapticFeedback.mediumImpact();
      try {
        if (Firebase.apps.isNotEmpty) {
          final uid = FirebaseAuth.instance.currentUser?.uid;
          if (uid != null) {
            await FirebaseFirestore.instance.collection('user_submissions').add({
              'uid': uid,
              'lang': l10n.languageCode,
              'title': title,
              'option_a': optionA,
              'option_b': optionB,
              'created_at': FieldValue.serverTimestamp(),
              'status': 'pending',
            });
          }
        }
        await AnalyticsService.logDilemmaSubmitted(lang: l10n.languageCode);
      } catch (_) {
        // Offline veya Firestore kuralı henüz deploy edilmemiş olsa bile
        // kullanıcının kendi kartını paylaşmasını engelleme.
      }
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.suggestSubmittedSnack)));
    } else {
      HapticFeedback.lightImpact();
    }

    if (!mounted) return;
    final navigator = Navigator.of(context);
    navigator.pop();
    if (!navigator.mounted) return;
    await SocialShareSheet.showDilemma(
      navigator.context,
      date: l10n.suggestCustomBadge,
      questionTitle: title,
      optionA: optionA,
      optionB: optionB,
      userChoice: 'A',
      percentA: 50,
      initialBlindMode: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: s.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: s.outlineVariant),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: s.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [AppColors.a, AppColors.b],
                      ),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(
                      Icons.lightbulb_outline_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      l10n.suggestDilemmaTitle,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                l10n.suggestDilemmaSubtitle,
                style: TextStyle(
                  color: s.onSurfaceVariant,
                  fontSize: 13.5,
                  height: 1.38,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _titleCtrl,
                maxLength: 140,
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.suggestQuestionLabel,
                  hintText: l10n.suggestQuestionHint,
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _aCtrl,
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.suggestOptionALabel,
                  prefixIcon: const Padding(
                    padding: EdgeInsets.all(10),
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: AppColors.a,
                      child: Text(
                        'A',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _bCtrl,
                maxLength: 80,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.suggestOptionBLabel,
                  prefixIcon: const Padding(
                    padding: EdgeInsets.all(10),
                    child: CircleAvatar(
                      radius: 12,
                      backgroundColor: AppColors.b,
                      child: Text(
                        'B',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 16),
              PremiumButton(
                label: l10n.suggestSubmitAndShare,
                icon: Icons.auto_awesome_rounded,
                enableSheen: true,
                loading: _submitting,
                gradient: const LinearGradient(
                  colors: [AppColors.a, AppColors.b],
                ),
                onPressed: () => _submit(saveToBackend: true),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: _submitting ? null : () => _submit(saveToBackend: false),
                icon: const Icon(Icons.ios_share_rounded, size: 18),
                label: Text(l10n.suggestOnlyShare),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
