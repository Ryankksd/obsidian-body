import 'package:intl/intl.dart';

import '../../features/workouts/domain/training_math.dart';
import '../../features/workouts/domain/training_models.dart';

/// Formatação PT-BR consistente em todo o app.
abstract final class Fmt {
  static final _dayMonth = DateFormat("d 'de' MMM", 'pt_BR');
  static final _full = DateFormat("EEEE, d 'de' MMMM", 'pt_BR');
  static final _short = DateFormat('dd/MM/yy', 'pt_BR');
  static final _time = DateFormat('HH:mm', 'pt_BR');
  static final _monthYear = DateFormat("MMMM 'de' y", 'pt_BR');
  static final _weekdayShort = DateFormat('EEE', 'pt_BR');

  static String dayMonth(DateTime d) => _dayMonth.format(d.toLocal());
  static String full(DateTime d) => _capitalize(_full.format(d.toLocal()));
  static String short(DateTime d) => _short.format(d.toLocal());
  static String time(DateTime d) => _time.format(d.toLocal());
  static String monthYear(DateTime d) => _capitalize(_monthYear.format(d.toLocal()));
  static String weekdayShort(DateTime d) => _capitalize(_weekdayShort.format(d.toLocal()).replaceAll('.', ''));

  static String _capitalize(String s) => s.isEmpty ? s : s[0].toUpperCase() + s.substring(1);

  /// Número com vírgula decimal e sem zeros inúteis: 82.5 → "82,5".
  static String number(num value, {int maxDecimals = 2}) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    var s = value.toStringAsFixed(maxDecimals);
    s = s.replaceFirst(RegExp(r'0+$'), '').replaceFirst(RegExp(r'\.$'), '');
    return s.replaceAll('.', ',');
  }

  /// Peso armazenado em kg exibido na unidade preferida.
  static String weight(double kg, WeightUnit unit, {bool withUnit = true}) {
    final v = unit == WeightUnit.lb ? TrainingMath.kgToLb(kg) : kg;
    final rounded = unit == WeightUnit.lb ? (v * 2).round() / 2 : (v * 100).round() / 100;
    return withUnit ? '${number(rounded)} ${unit.key}' : number(rounded);
  }

  /// Valor digitado na unidade preferida → kg (armazenamento).
  static double toKg(double value, WeightUnit unit) => unit == WeightUnit.lb ? TrainingMath.lbToKg(value) : value;

  static double fromKg(double kg, WeightUnit unit) => unit == WeightUnit.lb ? TrainingMath.kgToLb(kg) : kg;

  /// Tonelagem compacta: 12.450 kg → "12,4 t".
  static String tonnage(double kg, WeightUnit unit) {
    final v = fromKg(kg, unit);
    if (v >= 1000) return '${number(v / 1000, maxDecimals: 1)} ${unit == WeightUnit.kg ? 't' : 'k lb'}';
    return '${number(v, maxDecimals: 0)} ${unit.key}';
  }

  static String duration(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  static String durationHuman(Duration d) {
    if (d.inMinutes < 60) return '${d.inMinutes} min';
    final m = d.inMinutes.remainder(60);
    return m == 0 ? '${d.inHours} h' : '${d.inHours} h ${m.toString().padLeft(2, '0')}';
  }

  /// Parse tolerante: aceita "82,5" e "82.5".
  static double? parseDecimal(String text) => double.tryParse(text.trim().replaceAll(',', '.'));
}
