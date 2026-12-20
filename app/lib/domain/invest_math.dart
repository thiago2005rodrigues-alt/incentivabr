import 'dart:math' as math;

/// Contas de investimento usadas nas simulações. Tudo em centavos e sem
/// arredondamento acumulado: o arredondamento é feito só no fim.
///
/// As taxas aqui são SEMPRE de exemplo, informadas pela tela. Na integração,
/// a taxa vem do parceiro (ou do CDI/Selic oficial) e é mostrada com a data.
abstract final class InvestMath {
  /// Converte taxa ao ano (ex.: 0,10 = 10% a.a.) em taxa ao mês equivalente.
  static double monthlyRate(double yearly) => math.pow(1 + yearly, 1 / 12) - 1;

  /// Valor futuro de [initialCents] mais [monthlyCents] aportados no fim de
  /// cada mês, por [months] meses, à taxa anual [yearlyRate].
  static int futureValue({
    required int initialCents,
    required int monthlyCents,
    required int months,
    required double yearlyRate,
  }) {
    if (months <= 0) return initialCents;
    final i = monthlyRate(yearlyRate);
    final growth = math.pow(1 + i, months).toDouble();
    final fromInitial = initialCents * growth;
    final fromMonthly = i == 0 ? monthlyCents * months.toDouble() : monthlyCents * (growth - 1) / i;
    return (fromInitial + fromMonthly).round();
  }

  /// Quanto foi colocado do próprio bolso no período (sem rendimento).
  static int contributed({required int initialCents, required int monthlyCents, required int months}) =>
      initialCents + monthlyCents * (months < 0 ? 0 : months);

  /// Série mês a mês (inclui o mês 0) para desenhar o gráfico.
  static List<int> series({
    required int initialCents,
    required int monthlyCents,
    required int months,
    required double yearlyRate,
  }) =>
      [
        for (var m = 0; m <= months; m++)
          futureValue(initialCents: initialCents, monthlyCents: monthlyCents, months: m, yearlyRate: yearlyRate),
      ];

  /// Quanto um gasto evitado viraria se fosse investido por [months] meses.
  static int ifInvested(int cents, {int months = 12, double yearlyRate = 0.10}) =>
      futureValue(initialCents: cents, monthlyCents: 0, months: months, yearlyRate: yearlyRate);
}
