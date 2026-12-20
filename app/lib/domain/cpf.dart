/// Validação e formatação de CPF (dígitos verificadores da Receita Federal).
abstract final class Cpf {
  static String digits(String s) => s.replaceAll(RegExp(r'\D'), '');

  static bool isValid(String input) {
    final d = digits(input);
    if (d.length != 11) return false;
    if (RegExp(r'^(\d)\1{10}$').hasMatch(d)) return false; // 000.000.000-00 etc.
    final n = d.split('').map(int.parse).toList();
    int check(int len) {
      var sum = 0;
      for (var i = 0; i < len; i++) {
        sum += n[i] * (len + 1 - i);
      }
      final r = (sum * 10) % 11;
      return r == 10 ? 0 : r;
    }

    return check(9) == n[9] && check(10) == n[10];
  }

  /// 12345678909 -> 123.456.789-09 (formata o que já foi digitado).
  static String format(String input) {
    final d = digits(input);
    final b = StringBuffer();
    for (var i = 0; i < d.length && i < 11; i++) {
      if (i == 3 || i == 6) b.write('.');
      if (i == 9) b.write('-');
      b.write(d[i]);
    }
    return b.toString();
  }
}
