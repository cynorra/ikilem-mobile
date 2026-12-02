import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import '../services/account_deletion_service.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  Future<void> _confirmAndResetData(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Verilerimi Sıfırla'),
        content: const Text(
          'Tüm oy geçmişin, serin ve profil verilerin kalıcı olarak silinecek. Devam etmek istiyor musun?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Sil ve Sıfırla'),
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
    if (Firebase.apps.isEmpty) {
      return Scaffold(
        appBar: AppBar(
          title: const Text(
            'Zihin Haritan & Seri',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          centerTitle: true,
        ),
        body: _buildProfileContent(
          streak: 3,
          totalScore: 280,
          pragmatism: 0.35,
          risk: 0.45,
          individualism: 0.15,
        ),
      );
    }

    final uid = FirebaseAuth.instance.currentUser?.uid;

    if (uid == null) {
      return const Scaffold(
        body: Center(child: Text('Giriş yapılmadı')),
      );
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Zihin Haritan & Seri',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.delete_outline),
            tooltip: 'Verilerimi Sıfırla',
            onPressed: () => _confirmAndResetData(context),
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream:
            FirebaseFirestore.instance.collection('users').doc(uid).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final userData = (snapshot.hasData && snapshot.data!.exists)
              ? (snapshot.data!.data() as Map<String, dynamic>)
              : <String, dynamic>{};

          final streak = (userData['streak'] as num?)?.toInt() ?? 0;
          final totalScore = (userData['total_score'] as num?)?.toInt() ?? 0;

          // Eksen puanları (-1.0 ile +1.0 arası)
          final traits = (userData['traits'] as Map<String, dynamic>?) ?? {};
          final pragmatism = (traits['pragmatism'] as num?)?.toDouble() ?? 0.0;
          final risk = (traits['risk'] as num?)?.toDouble() ?? 0.0;
          final individualism =
              (traits['individualism'] as num?)?.toDouble() ?? 0.0;

          return _buildProfileContent(
            streak: streak,
            totalScore: totalScore,
            pragmatism: pragmatism,
            risk: risk,
            individualism: individualism,
          );
        },
      ),
    );
  }

  Widget _buildProfileContent({
    required int streak,
    required int totalScore,
    required double pragmatism,
    required double risk,
    required double individualism,
  }) {
    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. Streak & Puan Kartı
          Row(
            children: [
              Expanded(
                child: _buildMetricCard(
                  title: 'Günlük Seri',
                  value: '$streak Gün 🔥',
                  color: Colors.orange.shade50,
                  textColor: Colors.deepOrange,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _buildMetricCard(
                  title: 'İsabet Skoru',
                  value: '$totalScore P',
                  color: Colors.indigo.shade50,
                  textColor: Colors.indigo,
                ),
              ),
            ],
          ),
          const SizedBox(height: 32),

          const Text(
            'Karakter Pusulan',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'Verdiğin oylara göre şekillenen karar alma mekanizman:',
            style: TextStyle(color: Colors.grey, fontSize: 13),
          ),
          const SizedBox(height: 24),

          // 2. Eksen İbreleri (Linear Indicators)
          _buildTraitBar('İdealist', 'Pragmatist', pragmatism, Colors.blue),
          const SizedBox(height: 20),
          _buildTraitBar(
            'Garantici',
            'Risk Alan',
            risk,
            Colors.redAccent,
          ),
          const SizedBox(height: 20),
          _buildTraitBar(
            'Toplumcu',
            'Bireyci',
            individualism,
            Colors.teal,
          ),

          const Spacer(),

          // Unvan Rozeti
          Center(
            child: Chip(
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 8,
              ),
              backgroundColor: Colors.purple.shade50,
              label: Text(
                _deriveTitle(pragmatism, risk, individualism),
                style: const TextStyle(
                  fontWeight: FontWeight.bold,
                  color: Colors.purple,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildMetricCard({
    required String title,
    required String value,
    required Color color,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 13, color: Colors.black54),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTraitBar(
    String leftLabel,
    String rightLabel,
    double value,
    Color activeColor,
  ) {
    // value: -1.0 ile +1.0 arasında gelir. 0.0 ile 1.0 arasına normalize edilir.
    final normalized = ((value + 1.0) / 2.0).clamp(0.0, 1.0);

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              leftLabel,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
            Text(
              rightLabel,
              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
            ),
          ],
        ),
        const SizedBox(height: 6),
        LinearProgressIndicator(
          value: normalized,
          backgroundColor: Colors.grey.shade200,
          valueColor: AlwaysStoppedAnimation<Color>(activeColor),
          minHeight: 10,
          borderRadius: BorderRadius.circular(5),
        ),
      ],
    );
  }

  String _deriveTitle(double pragmatism, double risk, double individualism) {
    if (risk > 0.3 && pragmatism > 0.2) return 'Stratejik Risk Avcısı';
    if (individualism > 0.4) return 'Aykırı Bireyci';
    if (pragmatism < -0.3) return 'Saf İdealist';
    return 'Dengeli Gözlemci';
  }
}
