import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/data/open_finance.dart';
import 'package:incentiva_br/domain/reminders.dart';

final today = DateTime(2026, 12, 20, 10);

Bill bill(String id, int cents, int daysFromToday, {bool paid = false}) => Bill(
      id: id,
      bankId: 'nubank',
      title: id,
      amountCents: cents,
      dueDate: DateTime(2026, 12, 20).add(Duration(days: daysFromToday)),
      kind: BillKind.boleto,
      paid: paid,
    );

void main() {
  group('Antecedência pelo valor', () {
    test('R\$ 1.000 ou mais avisa com 1 mês, 1 semana, 3 dias, 1 dia e no dia', () {
      expect(Reminders.daysBefore(100000), [30, 7, 3, 1, 0]);
      expect(Reminders.daysBefore(250000), [30, 7, 3, 1, 0]);
    });
    test('de R\$ 200 a R\$ 999,99 avisa com 1 semana', () {
      expect(Reminders.daysBefore(20000), [7, 3, 1, 0]);
      expect(Reminders.daysBefore(99999), [7, 3, 1, 0]);
    });
    test('abaixo de R\$ 200 avisa com 3 dias', () {
      expect(Reminders.daysBefore(19999), [3, 1, 0]);
    });
  });

  group('Aviso do dia', () {
    test('conta grande avisa 30 dias antes, a pequena não', () {
      expect(Reminders.notifyToday(bill('grande', 150000, 30), today), isTrue);
      expect(Reminders.notifyToday(bill('pequena', 5000, 30), today), isFalse);
    });
    test('média avisa 7 dias antes', () {
      expect(Reminders.notifyToday(bill('media', 45000, 7), today), isTrue);
      expect(Reminders.notifyToday(bill('media', 45000, 6), today), isFalse);
    });
    test('atrasada avisa com 1, 7 e 30 dias e depois todo mês', () {
      for (final late in [1, 3, 7, 15, 30, 60, 90]) {
        expect(Reminders.notifyToday(bill('a', 5000, -late), today), isTrue, reason: '$late dias');
      }
      for (final late in [2, 10, 31, 45]) {
        expect(Reminders.notifyToday(bill('a', 5000, -late), today), isFalse, reason: '$late dias');
      }
    });
    test('conta paga não avisa', () {
      expect(Reminders.notifyToday(bill('p', 150000, 0, paid: true), today), isFalse);
    });
  });

  test('cronograma tem os avisos antes e depois do vencimento', () {
    final s = Reminders.schedule(bill('x', 150000, 40), horizonDays: 60);
    final due = DateTime(2026, 12, 20).add(const Duration(days: 40));
    expect(s.first, due.subtract(const Duration(days: 30)));
    expect(s, contains(due));
    expect(s.last, due.add(const Duration(days: 60)));
  });

  test('prioridade: atrasadas primeiro, depois hoje, depois as mais próximas', () {
    final bills = [
      bill('proxima-5', 30000, 5),
      bill('hoje', 8000, 0),
      bill('atrasada-2', 5000, -2),
      bill('atrasada-9', 5000, -9),
      bill('longe', 5000, 20), // fora da janela de uma conta pequena
      bill('proxima-5-maior', 90000, 5),
      bill('paga', 5000, -1, paid: true),
    ];
    final ids = Reminders.prioritized(bills, today).map((b) => b.id).toList();
    expect(ids, ['atrasada-9', 'atrasada-2', 'hoje', 'proxima-5-maior', 'proxima-5']);
  });

  test('textos e urgência', () {
    expect(Reminders.status(bill('a', 1, -1), today), 'Atrasada há 1 dia');
    expect(Reminders.status(bill('a', 1, 0), today), 'Vence hoje');
    expect(Reminders.status(bill('a', 1, 1), today), 'Vence amanhã');
    expect(Reminders.status(bill('a', 1, 12), today), 'Vence em 12 dias');
    expect(Reminders.urgency(bill('a', 1, -3), today), 2);
    expect(Reminders.urgency(bill('a', 1, 3), today), 1);
    expect(Reminders.urgency(bill('a', 1, 4), today), 0);
  });
}
