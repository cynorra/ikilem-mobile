const _monthsTr = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
];
const _daysTr = [
  'Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar',
];

const _monthsEn = [
  'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
  'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
];
const _daysEn = [
  'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday',
];

/// "2026-12-03" -> TR: "3 Aralık, Perşembe" / EN: "Dec 3, Thursday"
String formatDayLabel(String ymd, {String languageCode = 'tr'}) {
  final d = DateTime.tryParse(ymd);
  if (d == null) return ymd;
  if (languageCode == 'en') {
    return '${_monthsEn[d.month - 1]} ${d.day}, ${_daysEn[d.weekday - 1]}';
  }
  return '${d.day} ${_monthsTr[d.month - 1]}, ${_daysTr[d.weekday - 1]}';
}
