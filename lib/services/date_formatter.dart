/// Date formatting and time-of-day greeting helpers without requiring async locale init.
class DateFormatter {
  const DateFormatter._();

  static const _weekdays = <String>[
    'Senin',
    'Selasa',
    'Rabu',
    'Kamis',
    'Jumat',
    'Sabtu',
    'Minggu',
  ];

  static const _months = <String>[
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

  /// Returns an Indonesian greeting based on local hour of [now].
  static String greetingForTime(DateTime now) {
    final hour = now.hour;
    if (hour >= 4 && hour < 11) {
      return 'Selamat Pagi';
    }
    if (hour >= 11 && hour < 15) {
      return 'Selamat Siang';
    }
    if (hour >= 15 && hour < 19) {
      return 'Selamat Sore';
    }
    return 'Selamat Malam';
  }

  /// Formats [date] as e.g. "Sabtu, 12 Desember 2026".
  static String formatFullDate(DateTime date) {
    final weekday = _weekdays[date.weekday - 1];
    final month = _months[date.month - 1];
    return '$weekday, ${date.day} $month ${date.year}';
  }

  /// Formats [dateTime] as "HH:mm".
  static String formatTime(DateTime dateTime) {
    final hh = dateTime.hour.toString().padLeft(2, '0');
    final mm = dateTime.minute.toString().padLeft(2, '0');
    return '$hh:$mm';
  }

  /// Formats [dateTime] relative to [now] (e.g. "Hari ini, 13:20", "Kemarin, 08:10", or date).
  static String formatActivityTimestamp(DateTime dateTime, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    final targetDay = DateTime(dateTime.year, dateTime.month, dateTime.day);
    final diffDays = today.difference(targetDay).inDays;

    if (diffDays == 0) {
      return 'Hari ini, ${formatTime(dateTime)}';
    }
    if (diffDays == 1) {
      return 'Kemarin, ${formatTime(dateTime)}';
    }
    final monthShort = _months[dateTime.month - 1].substring(0, 3);
    return '${dateTime.day} $monthShort ${dateTime.year}, ${formatTime(dateTime)}';
  }

  /// Checks whether [a] and [b] fall on the same local calendar day.
  static bool isSameDay(DateTime a, DateTime b) {
    final localA = a.isUtc ? a.toLocal() : a;
    final localB = b.isUtc ? b.toLocal() : b;
    return localA.year == localB.year &&
        localA.month == localB.month &&
        localA.day == localB.day;
  }
}
