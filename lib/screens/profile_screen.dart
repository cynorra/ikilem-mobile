import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../l10n/app_localizations.dart';
import '../services/account_deletion_service.dart';
import '../services/account_link_service.dart';
import '../services/performance_monitor.dart';
import '../utils/app_session.dart';
import '../utils/badge_util.dart';
import '../utils/server_time_util.dart';
import '../utils/streak_util.dart';
import '../widgets/achievements_section.dart';
import '../widgets/premium_motion.dart';
import '../widgets/profile_content.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmAndResetData(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showPremiumDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.resetDataTitle),
        content: Text(l10n.resetDataMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: Text(l10n.resetDataConfirm),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      String message;
      try {
        await AccountDeletionService.deleteEntireUserData();
        message = l10n.resetDataDone;
        AppSession.restart();
      } catch (e, st) {
        PerformanceMonitor.recordNonFatal(e, st, reason: 'Account deletion');
        message = l10n.resetDataFailed;
      }
      messenger.showSnackBar(SnackBar(content: Text(message)));
    }
  }

  Future<void> _linkGoogle(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    String? message;
    try {
      final result = await AccountLinkService.linkGoogle(
        confirmSwitch: () async =>
            await showPremiumDialog<bool>(
              context: context,
              builder: (ctx) => AlertDialog(
                title: Text(l10n.switchAccountTitle),
                content: Text(l10n.switchAccountMessage),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, false),
                    child: Text(l10n.cancel),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(ctx, true),
                    child: Text(l10n.switchAccountConfirm),
                  ),
                ],
              ),
            ) ==
            true,
      );
      switch (result) {
        case LinkResult.linked:
        case LinkResult.switched:
          message = l10n.linkDone;
          AppSession.restart();
        case LinkResult.cancelled:
          break;
        case LinkResult.failed:
          message = l10n.linkFailed;
      }
    } catch (e, st) {
      PerformanceMonitor.recordNonFatal(e, st, reason: 'Google link');
      message = l10n.linkFailed;
    }
    if (message != null) messenger.showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _signOut(BuildContext context) async {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final confirmed = await showPremiumDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.signOutTitle),
        content: Text(l10n.signOutMessage),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.cancel),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.signOutButton),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await AccountLinkService.signOut();
      AppSession.restart();
      messenger.showSnackBar(SnackBar(content: Text(l10n.signedOutDone)));
    } catch (e, st) {
      PerformanceMonitor.recordNonFatal(e, st, reason: 'Sign out');
      messenger.showSnackBar(SnackBar(content: Text(l10n.linkFailed)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final uid = Firebase.apps.isEmpty
        ? null
        : FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(title: Text(l10n.profileTitle)),
      body: uid == null
          ? const ProfileContent(
              streak: 0,
              totalScore: 0,
              pragmatism: 0,
              risk: 0,
              individualism: 0,
            )
          : StreamBuilder<DocumentSnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting &&
                    !snapshot.hasData) {
                  return const BrandedLoader();
                }

                final rawData =
                    (!snapshot.hasError &&
                        snapshot.hasData &&
                        snapshot.data!.exists)
                    ? snapshot.data!.data()
                    : null;
                final userData = rawData is Map<String, dynamic>
                    ? rawData
                    : <String, dynamic>{};

                final traits =
                    (userData['traits'] as Map<String, dynamic>?) ?? {};

                return ProfileContent(
                  streak: StreakUtil.effective(
                    (userData['streak'] as num?)?.toInt() ?? 0,
                    userData['last_vote_date'] as String?,
                    ServerTimeUtil.getTodayDateString(),
                  ),
                  totalScore: (userData['total_score'] as num?)?.toInt() ?? 0,
                  pragmatism: (traits['pragmatism'] as num?)?.toDouble() ?? 0,
                  risk: (traits['risk'] as num?)?.toDouble() ?? 0,
                  individualism:
                      (traits['individualism'] as num?)?.toDouble() ?? 0,
                  achievements: AchievementsSection(
                    stats: BadgeStats.fromUser(userData),
                  ),
                  onReset: () => _confirmAndResetData(context),
                  accountEmail:
                      AccountLinkService.isLinked ? AccountLinkService.email : null,
                  onLinkGoogle: AccountLinkService.isLinked
                      ? null
                      : () => _linkGoogle(context),
                  onSignOut: AccountLinkService.isLinked
                      ? () => _signOut(context)
                      : null,
                );
              },
            ),
    );
  }
}
