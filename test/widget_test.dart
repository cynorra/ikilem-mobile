import 'package:dilemma/utils/fallback_dilemma.dart';
import 'package:dilemma/utils/locale_helper.dart';
import 'package:dilemma/utils/server_time_util.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('FallbackDilemma provides valid default question', () {
    final q = FallbackDilemma.defaultQuestion;
    expect(LocaleHelper.extractTitle(q), isNotEmpty);
    expect(LocaleHelper.extractOptionA(q), isNotEmpty);
    expect(LocaleHelper.extractOptionB(q), isNotEmpty);
  });

  test('ServerTimeUtil returns YYYY-MM-DD formatted dates', () {
    final regex = RegExp(r'^\d{4}-\d{2}-\d{2}$');
    expect(regex.hasMatch(ServerTimeUtil.getTodayDateString()), isTrue);
    expect(regex.hasMatch(ServerTimeUtil.getYesterdayDateString()), isTrue);
  });
}
