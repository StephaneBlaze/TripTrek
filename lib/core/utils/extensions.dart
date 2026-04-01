import 'package:intl/intl.dart';

extension DateTimeExt on DateTime {
  String toDisplayDate() => DateFormat('dd/MM/yyyy').format(this);
  String toDisplayDateShort() => DateFormat('dd MMM', 'fr_FR').format(this);
  String toIso() => toIso8601String();
}

extension StringExt on String {
  DateTime toDateTime() => DateTime.parse(this);
  bool get isNotBlank => trim().isNotEmpty;
}

extension DoubleExt on double {
  String toKm() => '${toStringAsFixed(1)} km';
  String toEuro() => '${toStringAsFixed(2)} €';
  String toMeter() => '${toStringAsFixed(0)} m';
}

extension IntExt on int {
  String toGrams() => '$this g';
  String toKg() => '${(this / 1000).toStringAsFixed(2)} kg';
  String toMinutes() {
    if (this < 60) return '${this}min';
    final h = this ~/ 60;
    final m = this % 60;
    return m == 0 ? '${h}h' : '${h}h${m.toString().padLeft(2, '0')}';
  }
}
