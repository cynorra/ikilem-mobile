import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';

import '../services/account_deletion_service.dart';
import '../widgets/profile_content.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmAndResetData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verilerini sıfırla'),
        content: const Text(
          'Tüm oy geçmişin, serin ve profil verilerin kalıcı olarak silinecek. Bu işlem geri alınamaz.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(
              foregroundColor: Theme.of(ctx).colorScheme.error,
            ),
            child: const Text('Sil ve sıfırla'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await AccountDeletionService.deleteEntireUserData();
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Hesap ve veriler sıfırlandı.')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = Firebase.apps.isEmpty
        ? null
        : FirebaseAuth.instance.currentUser?.uid;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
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
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final userData = (snapshot.hasData && snapshot.data!.exists)
                    ? (snapshot.data!.data() as Map<String, dynamic>)
                    : <String, dynamic>{};

                final traits =
                    (userData['traits'] as Map<String, dynamic>?) ?? {};

                return ProfileContent(
                  streak: (userData['streak'] as num?)?.toInt() ?? 0,
                  totalScore: (userData['total_score'] as num?)?.toInt() ?? 0,
                  pragmatism: (traits['pragmatism'] as num?)?.toDouble() ?? 0,
                  risk: (traits['risk'] as num?)?.toDouble() ?? 0,
                  individualism:
                      (traits['individualism'] as num?)?.toDouble() ?? 0,
                  onReset: () => _confirmAndResetData(context),
                );
              },
            ),
    );
  }
}
