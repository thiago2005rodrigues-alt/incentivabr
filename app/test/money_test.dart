import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/domain/money.dart';

void main() {
  test('formata reais no padrão brasileiro', () {
    expect(formatBRL(0), 'R\$ 0,00');
    expect(formatBRL(500), 'R\$ 5,00');
    expect(formatBRL(124890), 'R\$ 1.248,90');
    expect(formatBRL(123456789), 'R\$ 1.234.567,89');
    expect(formatBRL(-1850), '−R\$ 18,50');
    expect(formatBRL(900, showPlus: true), '+R\$ 9,00');
  });

  test('forma curta omite centavos redondos', () {
    expect(formatBRLShort(50000), 'R\$ 500');
    expect(formatBRLShort(1250), 'R\$ 12,50');
  });
}
