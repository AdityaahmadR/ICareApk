class AppDateFormatter {
  AppDateFormatter._();

  static const List<String> _dayNames = [
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const List<String> _fullMonthNames = [
    'Januari',
    'Februari',
    'Maret',
    'April',
    'Mei',
    'Juni',
    'Juli',
    'Agustus',
    'September',
    'Oktober',
    'November',
    'Desember',
  ];

  static const List<String> _shortMonthNames = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

  /// Format header Home: "Jumat. 20 November 2026"
  static String formatFullIndonesianDate(DateTime dt) {
    final dayName = _dayNames[dt.weekday - 1];
    final monthName = _fullMonthNames[dt.month - 1];
    return '$dayName. ${dt.day} $monthName ${dt.year}';
  }

  /// Format kartu History: "20 Nov 2026"
  static String formatShortDate(DateTime dt) {
    final monthName = _shortMonthNames[dt.month - 1];
    return '${dt.day} $monthName ${dt.year}';
  }

  /// Format jam: "09.58"
  static String formatTime(DateTime dt) {
    final hour = dt.hour.toString().padLeft(2, '0');
    final minute = dt.minute.toString().padLeft(2, '0');
    return '$hour.$minute';
  }
}