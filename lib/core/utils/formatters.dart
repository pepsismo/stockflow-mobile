/// Utilidades de formato para moneda ARS y fechas legibles en español (sin depender de locales externos).
class Formatters {
  Formatters._();

  static String currencyArs(num value) {
    final isNegative = value < 0;
    final absVal = value.abs().toDouble();
    final fixed = absVal.toStringAsFixed(2);
    final parts = fixed.split('.');
    final intPart = parts[0];
    final decPart = parts[1];

    final buffer = StringBuffer();
    for (int i = 0; i < intPart.length; i++) {
      final remaining = intPart.length - i;
      buffer.write(intPart[i]);
      if (remaining > 1 && remaining % 3 == 1) {
        buffer.write('.');
      }
    }

    final sign = isNegative ? '-' : '';
    return '$sign\$ ${buffer.toString()},$decPart';
  }

  static String shortDateTime(String? isoStr) {
    if (isoStr == null || isoStr.isEmpty) return '—';
    final parsed = DateTime.tryParse(isoStr);
    if (parsed == null) return isoStr;
    final local = parsed.toLocal();
    final day = local.day.toString().padLeft(2, '0');
    final month = local.month.toString().padLeft(2, '0');
    final year = local.year.toString();
    final hour = local.hour.toString().padLeft(2, '0');
    final min = local.minute.toString().padLeft(2, '0');
    return '$day/$month/$year $hour:$min';
  }
}
