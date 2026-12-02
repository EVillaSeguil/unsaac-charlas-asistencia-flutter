import 'package:intl/intl.dart';

/// Formateadores de fecha y hora consistentes para la interfaz en español.
class DateFormatter {
  DateFormatter._();

  static final DateFormat _isoDate = DateFormat('yyyy-MM-dd');
  static final DateFormat _shortDate = DateFormat('dd/MM/yyyy');
  static final DateFormat _readableDate = DateFormat('dd MMM yyyy', 'es');
  static final DateFormat _dateTime = DateFormat('dd/MM/yyyy HH:mm');

  static String toIsoDate(DateTime date) => _isoDate.format(date);

  static String toShortDate(DateTime date) => _shortDate.format(date);

  static String toReadableDate(DateTime date) {
    try {
      return _readableDate.format(date);
    } catch (_) {
      return _shortDate.format(date);
    }
  }

  static String toDateTime(DateTime date) => _dateTime.format(date);

  static DateTime? tryParseIsoDate(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return null;
    return DateTime.tryParse(trimmed);
  }
}
