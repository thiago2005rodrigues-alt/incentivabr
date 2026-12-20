/// Formata centavos em reais no padrão brasileiro: R$ 1.234,56.
String formatBRL(int cents, {bool symbol = true, bool showPlus = false}) {
  final negative = cents < 0;
  final abs = cents.abs();
  final reais = abs ~/ 100;
  final centavos = (abs % 100).toString().padLeft(2, '0');
  final digits = reais.toString();
  final buf = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final fromEnd = digits.length - i;
    buf.write(digits[i]);
    if (fromEnd > 1 && fromEnd % 3 == 1) buf.write('.');
  }
  final body = '${symbol ? 'R\$ ' : ''}$buf,$centavos';
  if (negative) return '−$body';
  if (showPlus && cents > 0) return '+$body';
  return body;
}

/// Formata sem centavos quando o valor é redondo: R$ 500 ou R$ 12,50.
String formatBRLShort(int cents) {
  if (cents % 100 == 0) {
    final full = formatBRL(cents);
    return full.substring(0, full.length - 3);
  }
  return formatBRL(cents);
}

/// Datas curtas em pt-BR relativas a [now].
String formatDay(DateTime d, {DateTime? now}) {
  final n = now ?? DateTime.now();
  final today = DateTime(n.year, n.month, n.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Hoje';
  if (diff == 1) return 'Ontem';
  return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}';
}

String formatTime(DateTime d) =>
    '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
