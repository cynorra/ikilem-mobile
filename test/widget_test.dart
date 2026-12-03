import 'dart:ui';

import 'package:dilemma/l10n/app_localizations.dart';
import 'package:dilemma/utils/date_label.dart';
import 'package:dilemma/utils/fallback_dilemma.dart';
import 'package:dilemma/utils/locale_helper.dart';
import 'package:dilemma/utils/server_time_util.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FallbackDilemma provides valid bilingual TR & EN questions', () {
    final q = FallbackDilemma.defaultQuestion;
    expect(LocaleHelper.extractTitle(q, lang: 'tr'), isNotEmpty);
    expect(LocaleHelper.extractOptionA(q, lang: 'tr'), isNotEmpty);
    expect(LocaleHelper.extractOptionB(q, lang: 'tr'), isNotEmpty);

    expect(LocaleHelper.extractTitle(q, lang: 'en'), isNotEmpty);
    expect(LocaleHelper.extractOptionA(q, lang: 'en'), isNotEmpty);
    expect(LocaleHelper.extractOptionB(q, lang: 'en'), isNotEmpty);
    expect(
      LocaleHelper.extractTitle(q, lang: 'tr'),
      isNot(LocaleHelper.extractTitle(q, lang: 'en')),
    );
  });

  test('formatDayLabel formats dates properly in TR and EN', () {
    expect(
      formatDayLabel('2026-12-03', languageCode: 'tr'),
      '3 Aralık, Perşembe',
    );
    expect(
      formatDayLabel('2026-12-03', languageCode: 'en'),
      'Dec 3, Thursday',
    );
  });

  test('AppLocalizations provides complete TR and EN strings', () {
    const tr = AppLocalizations(Locale('tr'));
    const en = AppLocalizations(Locale('en'));

    expect(tr.appTitle, 'İkilem');
    expect(en.appTitle, 'Dilemma');
    expect(tr.lockDecision, 'Kararımı kilitle');
    expect(en.lockDecision, 'Lock my decision');
    expect(tr.archetypeTitle(0.5, 0.5, 0), 'Stratejik Risk Avcısı');
    expect(en.archetypeTitle(0.5, 0.5, 0), 'Strategic Risk-Taker');
  });

  test('ServerTimeUtil returns YYYY-MM-DD formatted dates', () {
    final regex = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    expect(regex.hasMatch(ServerTimeUtil.getTodayDateString()), isTrue);
    expect(regex.hasMatch(ServerTimeUtil.getYesterdayDateString()), isTrue);
  });
}
