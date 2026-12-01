import 'package:intl/intl.dart';

class DateFormatter {
  static String formatDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'Date inconnue';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd MMMM yyyy', 'fr_FR').format(date);
    } catch (_) {
      try {
        final date = DateTime.parse(dateStr);
        return DateFormat('dd/MM/yyyy').format(date);
      } catch (_) {
        return dateStr;
      }
    }
  }

  static String formatShortDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return '-';
    try {
      final date = DateTime.parse(dateStr);
      return DateFormat('dd/MM/yyyy').format(date);
    } catch (_) {
      return dateStr;
    }
  }

  static String formatTime(String? timeStr) {
    if (timeStr == null || timeStr.isEmpty) return '-';
    if (timeStr.length >= 5) {
      return timeStr.substring(0, 5);
    }
    return timeStr;
  }

  static String formatFullDate(String? dateStr) {
    if (dateStr == null || dateStr.isEmpty) return 'Date inconnue';
    try {
      final date = DateTime.parse(dateStr);
      final formatted = DateFormat('EEEE d MMMM yyyy', 'fr_FR').format(date);
      return formatted[0].toUpperCase() + formatted.substring(1);
    } catch (_) {
      return formatDate(dateStr);
    }
  }

  static String formatDayShort(DateTime date) {
    final name = DateFormat('E', 'fr_FR').format(date);
    return name.replaceAll('.', '').toUpperCase();
  }

  static String formatMonthYear(DateTime date) {
    final formatted = DateFormat('MMMM yyyy', 'fr_FR').format(date);
    return formatted[0].toUpperCase() + formatted.substring(1);
  }

  static String formatSessionTime(String? start, String? end) {
    return '${formatTime(start)} - ${formatTime(end)}';
  }
}
