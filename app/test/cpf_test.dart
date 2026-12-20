import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/domain/cpf.dart';

void main() {
  test('aceita CPF válido, com ou sem máscara', () {
    expect(Cpf.isValid('529.982.247-25'), isTrue);
    expect(Cpf.isValid('52998224725'), isTrue);
  });

  test('recusa dígito errado, tamanho errado e números repetidos', () {
    expect(Cpf.isValid('529.982.247-24'), isFalse);
    expect(Cpf.isValid('123'), isFalse);
    expect(Cpf.isValid('111.111.111-11'), isFalse);
  });

  test('formata enquanto digita', () {
    expect(Cpf.format('5299822'), '529.982.2');
    expect(Cpf.format('52998224725'), '529.982.247-25');
    expect(Cpf.format('529982247251234'), '529.982.247-25');
  });
}
