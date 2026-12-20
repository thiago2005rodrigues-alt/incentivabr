import '../data/open_finance.dart';

/// Regras de aviso das contas a pagar. Funções puras, testadas em
/// test/reminders_test.dart.
///
/// ANTES DO VENCIMENTO (depende do valor):
///   R$ 1.000 ou mais ......... 30, 7, 3 e 1 dia antes, e no dia
///   de R$ 200 a R$ 999,99 .... 7, 3 e 1 dia antes, e no dia
///   abaixo de R$ 200 ......... 3 e 1 dia antes, e no dia
///
/// DEPOIS DO VENCIMENTO (atrasada):
///   1, 3, 7, 15 e 30 dias de atraso, e depois a cada 30 dias.
abstract final class Reminders {
  static const _overdueSteps = [1, 3, 7, 15, 30];

  /// Dias de antecedência dos avisos para uma conta desse valor.
  static List<int> daysBefore(int cents) {
    if (cents >= 100000) return const [30, 7, 3, 1, 0];
    if (cents >= 20000) return const [7, 3, 1, 0];
    return const [3, 1, 0];
  }

  /// Janela em que a conta já aparece na central (o primeiro aviso).
  static int windowDays(int cents) => daysBefore(cents).first;

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  /// Dias até o vencimento (negativo = atrasada).
  static int daysUntil(Bill b, DateTime today) => _day(b.dueDate).difference(_day(today)).inDays;

  /// Há aviso para mandar hoje? (o que um agendador de notificações dispararia)
  static bool notifyToday(Bill b, DateTime today) {
    if (b.paid) return false;
    final d = daysUntil(b, today);
    if (d >= 0) return daysBefore(b.amountCents).contains(d);
    final late = -d;
    return _overdueSteps.contains(late) || (late > 30 && late % 30 == 0);
  }

  /// Todas as datas de aviso de uma conta, até [horizonDays] depois do vencimento.
  static List<DateTime> schedule(Bill b, {int horizonDays = 90}) {
    final due = _day(b.dueDate);
    final out = <DateTime>[
      for (final d in daysBefore(b.amountCents)) due.subtract(Duration(days: d)),
      for (final d in _overdueSteps) due.add(Duration(days: d)),
      for (var d = 60; d <= horizonDays; d += 30) due.add(Duration(days: d)),
    ];
    out.sort();
    return out;
  }

  /// A conta aparece na central de avisos hoje?
  static bool isActive(Bill b, DateTime today) {
    if (b.paid) return false;
    final d = daysUntil(b, today);
    return d < 0 || d <= windowDays(b.amountCents);
  }

  /// Ordena por prioridade: atrasadas primeiro (mais atraso antes), depois as
  /// que vencem hoje, depois as próximas (mais perto antes). Empate: maior valor.
  static List<Bill> prioritized(Iterable<Bill> bills, DateTime today) {
    final list = bills.where((b) => isActive(b, today)).toList();
    int group(Bill b) {
      final d = daysUntil(b, today);
      return d < 0 ? 0 : (d == 0 ? 1 : 2);
    }

    list.sort((a, b) {
      final g = group(a).compareTo(group(b));
      if (g != 0) return g;
      final da = daysUntil(a, today), db = daysUntil(b, today);
      if (da != db) return da.compareTo(db); // mais atrasada (mais negativo) ou mais próxima primeiro
      return b.amountCents.compareTo(a.amountCents);
    });
    return list;
  }

  /// Texto curto do estado da conta.
  static String status(Bill b, DateTime today) {
    if (b.paid) return 'Paga';
    final d = daysUntil(b, today);
    if (d < 0) return -d == 1 ? 'Atrasada há 1 dia' : 'Atrasada há ${-d} dias';
    if (d == 0) return 'Vence hoje';
    if (d == 1) return 'Vence amanhã';
    return 'Vence em $d dias';
  }

  /// Nível de urgência para a cor: 2 = atrasada, 1 = vence em até 3 dias, 0 = tranquilo.
  static int urgency(Bill b, DateTime today) {
    if (b.paid) return 0;
    final d = daysUntil(b, today);
    if (d < 0) return 2;
    return d <= 3 ? 1 : 0;
  }
}
