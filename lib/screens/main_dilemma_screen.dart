import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/analytics_service.dart';
import '../services/settlement_service.dart';
import '../services/vote_service.dart';
import '../utils/fallback_dilemma.dart';
import '../utils/locale_helper.dart';
import '../utils/server_time_util.dart';
import '../utils/story_share_util.dart';
import '../widgets/dilemma_ad_banner.dart';
import '../widgets/result_bar.dart';

class MainDilemmaScreen extends StatefulWidget {
  const MainDilemmaScreen({super.key});

  @override
  State<MainDilemmaScreen> createState() => _MainDilemmaScreenState();
}

class _MainDilemmaScreenState extends State<MainDilemmaScreen> {
  final GlobalKey _shareKey = GlobalKey();
  VoteService? _voteService;
  SettlementService? _settlementService;

  late String _todayDate;
  late String _yesterdayDate;

  bool _isLoading = true;
  bool _hasVotedToday = false;
  String? _userChoice; // 'A' veya 'B'
  double _predictedPercentA = 50.0;
  bool _showPredictionSlider = false;

  Map<String, dynamic>? _questionData;

  @override
  void initState() {
    super.initState();
    _todayDate = ServerTimeUtil.getTodayDateString();
    _yesterdayDate = ServerTimeUtil.getYesterdayDateString();
    _initializeDay();
  }

  Future<void> _initializeDay() async {
    final prefs = await SharedPreferences.getInstance();
    final hasFirebase = Firebase.apps.isNotEmpty;

    if (hasFirebase) {
      _voteService ??= VoteService();
      _settlementService ??= SettlementService();

      // 1. Önceki günün puanlamasını arka planda sessizce kontrol et
      _settlementService!.checkAndSettleYesterday(_yesterdayDate).then((result) {
        if (result != null && mounted) {
          _showYesterdayScoreDialog(result);
        }
      });
    }

    // 2. Yerel cache'ten bugünkü oy durumunu kontrol et (Gereksiz Firestore okumasını önler)
    final cachedChoice = prefs.getString('voted_$_todayDate');
    if (cachedChoice != null) {
      _hasVotedToday = true;
      _userChoice = cachedChoice;
    }

    // 3. Günün sorusunu Firestore'dan çek; yoksa son aktif soruyu veya offline fallback'i kullan
    if (!hasFirebase) {
      _questionData = FallbackDilemma.defaultQuestion;
    } else {
      try {
        final doc = await FirebaseFirestore.instance
            .collection('questions')
            .doc(_todayDate)
            .get(const GetOptions(source: Source.serverAndCache));

        if (doc.exists && doc.data() != null) {
          _questionData = doc.data();
        } else {
          final fallback = await FirebaseFirestore.instance
              .collection('questions')
              .orderBy(FieldPath.documentId, descending: true)
              .limit(1)
              .get();
          if (fallback.docs.isNotEmpty) {
            _questionData = fallback.docs.first.data();
          } else {
            _questionData = FallbackDilemma.defaultQuestion;
          }
        }
      } catch (e) {
        debugPrint('Soru yükleme hatası (fallback devreye alındı): $e');
        _questionData = FallbackDilemma.defaultQuestion;
      }
    }

    if (mounted) {
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _onOptionSelected(String choice) {
    HapticFeedback.lightImpact();
    setState(() {
      _userChoice = choice;
      _showPredictionSlider = true;
    });
  }

  Future<void> _submitVoteAndPrediction() async {
    HapticFeedback.heavyImpact();
    setState(() {
      _isLoading = true;
    });

    try {
      final predicted = _predictedPercentA.round();
      if (Firebase.apps.isNotEmpty) {
        _voteService ??= VoteService();
        await _voteService!.castVoteAndPrediction(
          todayDate: _todayDate,
          choice: _userChoice!,
          predictedA: predicted,
        );
      }

      await AnalyticsService.logVoteCast(_userChoice!, predicted);

      // Yerel hafızaya kaydet
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('voted_$_todayDate', _userChoice!);

      if (mounted) {
        setState(() {
          _hasVotedToday = true;
          _showPredictionSlider = false;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(e.toString())),
        );
      }
    }
  }

  void _showYesterdayScoreDialog(Map<String, dynamic> result) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Dünün Sonuçları Kesinleşti!'),
        content: Text(
          "Dünkü tahmininde sapman: %${result['delta']}\n"
          "Kazanılan Puan: +${result['earned_score']} Puan 🎉",
          style: const TextStyle(fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Harika'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    if (_questionData == null) {
      return const Scaffold(
        body: Center(child: Text('Bugünün ikilemi hazırlanıyor...')),
      );
    }

    final title = LocaleHelper.extractTitle(_questionData!);
    final optionA = LocaleHelper.extractOptionA(_questionData!);
    final optionB = LocaleHelper.extractOptionB(_questionData!);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Günün İkilemi',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        actions: [
          if (_hasVotedToday)
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: () async {
                await StoryShareUtil.captureAndShare(_shareKey);
                await AnalyticsService.logStoryShared(_todayDate);
              },
            ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
          child: Column(
            children: [
              Expanded(
                child: RepaintBoundary(
                  key: _shareKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Tarih ve Rozet
                      Center(
                        child: Chip(
                          label: Text(_todayDate),
                          backgroundColor:
                              Theme.of(context).colorScheme.surfaceContainerHighest,
                        ),
                      ),
                      const SizedBox(height: 16),

                      // Soru Başlığı
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 24),

                      // Oy Verilmediyse: Seçenek Kartları
                      if (!_hasVotedToday) ...[
                        Expanded(
                          child: Column(
                            children: [
                              _buildChoiceCard(
                                label: 'A',
                                text: optionA,
                                color: Colors.blueAccent,
                                isSelected: _userChoice == 'A',
                                onTap: () => _onOptionSelected('A'),
                              ),
                              const SizedBox(height: 16),
                              _buildChoiceCard(
                                label: 'B',
                                text: optionB,
                                color: Colors.deepPurpleAccent,
                                isSelected: _userChoice == 'B',
                                onTap: () => _onOptionSelected('B'),
                              ),
                            ],
                          ),
                        ),

                        // Tahmin Slider Alanı (A veya B seçildikten sonra alttan açılır)
                        if (_showPredictionSlider) ...[
                          const SizedBox(height: 12),
                          _buildPredictionControl(),
                        ],
                      ] else ...[
                        // Oy Verildiyse: Canlı Sonuç Barı ve Topluluk Durumu
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              LiveResultBar(
                                todayDate: _todayDate,
                                optionA: optionA,
                                optionB: optionB,
                                userChoice: _userChoice!,
                              ),
                              const SizedBox(height: 32),
                              Text(
                                'Senin Seçimin: Seçenek $_userChoice',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 8),
                              const Text(
                                "Puanın ve sıralaman bu gece 23:59'da netleşecek.",
                                style:
                                    TextStyle(color: Colors.grey, fontSize: 13),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              if (_hasVotedToday) ...[
                const SizedBox(height: 12),
                const DilemmaAdBanner(),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChoiceCard({
    required String label,
    required String text,
    required Color color,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            color: isSelected
                ? color.withValues(alpha: 0.15)
                : Theme.of(context).cardColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? color : Colors.grey.shade300,
              width: isSelected ? 2.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 10,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          padding: const EdgeInsets.all(16),
          // Centered when it fits, scrolls instead of overflowing on short screens / large fonts.
          child: LayoutBuilder(
            builder: (context, constraints) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: constraints.maxHeight),
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: color,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        text,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPredictionControl() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Text(
            'Sence kitlenin yüzde kaçı A diyecek? (%${_predictedPercentA.round()})',
            style: const TextStyle(fontWeight: FontWeight.w600),
          ),
          Slider(
            value: _predictedPercentA,
            min: 0,
            max: 100,
            divisions: 100,
            activeColor: Colors.blueAccent,
            onChanged: (val) {
              setState(() => _predictedPercentA = val);
            },
          ),
          ElevatedButton(
            onPressed: _submitVoteAndPrediction,
            style: ElevatedButton.styleFrom(
              minimumSize: const Size.fromHeight(48),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
            child: const Text('Kararımı ve Tahminimi Kilitle'),
          ),
        ],
      ),
    );
  }
}
