import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:incentiva_br/data/app_state.dart';
import 'package:incentiva_br/features/onboarding/auth_sheets.dart';
import 'package:incentiva_br/main.dart';
import 'package:incentiva_br/services/backend.dart';

/// Servidor falso: guarda contas em memória, como o Supabase faria.
class FakeBackend extends OfflineBackend {
  FakeBackend();

  final Map<String, (String name, String email, String pass)> byCpf = {};
  Account? _current;
  int signOuts = 0;

  @override
  bool get online => true;
  @override
  Account? get current => _current;

  @override
  Future<AuthResult> signUp({required String name, required String email, required String cpf, required String password}) async {
    final d = cpf.replaceAll(RegExp(r'\D'), '');
    if (byCpf.containsKey(d)) return const AuthResult.fail('Já existe uma conta com esse CPF. Use Entrar.');
    byCpf[d] = (name, email, password);
    return AuthResult.ok(_current = Account(id: d, fullName: name, email: email, cpfLast2: d.substring(9)));
  }

  @override
  Future<AuthResult> signIn({required String login, required String password}) async {
    final d = login.replaceAll(RegExp(r'\D'), '');
    final acc = byCpf[d];
    if (acc == null || acc.$3 != password) return const AuthResult.fail('CPF, e-mail ou senha incorretos.');
    return AuthResult.ok(_current = Account(id: d, fullName: acc.$1, email: acc.$2, cpfLast2: d.substring(9)));
  }

  @override
  Future<void> signOut() async {
    signOuts++;
    _current = null;
  }
}

Future<AppState> _boot(WidgetTester tester, FakeBackend backend) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  final state = AppState()
    ..showIntro = false
    ..backend = backend;
  await tester.pumpWidget(IncentivaApp(state: state));
  await tester.pumpAndSettle();
  return state;
}

void main() {
  group('Senha', () {
    test('regras mínimas iguais às do servidor', () {
      expect(PasswordRules.problem('abc12'), isNotNull);
      expect(PasswordRules.problem('abcdefgh'), isNotNull);
      expect(PasswordRules.problem('12345678'), isNotNull);
      expect(PasswordRules.problem('juba2026'), isNull);
      expect(PasswordRules.strength('juba2026'), 1);
      expect(PasswordRules.strength('Juba-2026-forte'), 2);
    });
  });

  testWidgets('abrir conta: CPF inválido é barrado, válido entra e mostra o nome; sair volta para a entrada',
      (tester) async {
    final backend = FakeBackend();
    final state = await _boot(tester, backend);

    expect(find.text('Tudo aberto para você'), findsOneWidget);
    await tester.ensureVisible(find.text('Abrir minha conta grátis'));
    await tester.tap(find.text('Abrir minha conta grátis'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextField, 'Nome completo'), 'Thiago Rodrigues');
    await tester.enterText(find.widgetWithText(TextField, 'E-mail'), 'thiago@exemplo.com');
    await tester.enterText(find.widgetWithText(TextField, 'CPF'), '11111111111');
    await tester.enterText(find.widgetWithText(TextField, 'Crie uma senha'), 'juba2026');
    await tester.enterText(find.widgetWithText(TextField, 'Repita a senha'), 'juba2026');
    await tester.pumpAndSettle();
    expect(find.text('CPF inválido'), findsOneWidget);

    // CPF válido (dígitos verificadores certos).
    await tester.enterText(find.widgetWithText(TextField, 'CPF'), '52998224725');
    await tester.ensureVisible(find.byType(CheckboxListTile));
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.widgetWithText(FilledButton, 'Abrir minha conta'));
    await tester.tap(find.widgetWithText(FilledButton, 'Abrir minha conta'));
    await tester.pumpAndSettle();

    expect(state.signedIn, isTrue);
    expect(state.userCpfMasked, '***.***.***-25');
    expect(find.text('Olá, Thiago'), findsOneWidget);
    expect(find.text('TR'), findsOneWidget);

    // Perfil pelo avatar e sair.
    await tester.tap(find.byTooltip('Perfil'));
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Sair da conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sair da conta'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Sair'));
    await tester.pumpAndSettle();
    expect(state.signedIn, isFalse);
    expect(backend.signOuts, 1);
    expect(find.textContaining('Seu dinheiro cresce quando'), findsOneWidget);

    // Entrar de novo com CPF e senha errada, depois certa.
    await tester.ensureVisible(find.text('Já tenho conta: entrar'));
    await tester.tap(find.text('Já tenho conta: entrar'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'CPF ou e-mail'), '52998224725');
    await tester.enterText(find.widgetWithText(TextField, 'Senha'), 'errada123');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('CPF, e-mail ou senha incorretos.'), findsOneWidget);
    await tester.enterText(find.widgetWithText(TextField, 'Senha'), 'juba2026');
    await tester.tap(find.widgetWithText(FilledButton, 'Entrar'));
    await tester.pumpAndSettle();
    expect(find.text('Olá, Thiago'), findsOneWidget);
  });

  test('bancos reais: monta saldo, velas e contas a partir das linhas sincronizadas', () {
    final now = DateTime(2026, 12, 20, 12);
    final banks = RealBanks.build(
      accounts: [
        {'id': 'a1', 'institution': 'Nubank', 'type': 'BANK', 'balance_cents': 100000},
        {
          'id': 'a2', 'institution': 'Nubank', 'type': 'CREDIT', 'balance_cents': -50000, 'name': 'Nubank Ultravioleta',
          'number_masked': '•••• 4417', 'credit_limit_cents': 800000, 'available_limit_cents': 750000,
          'card_brand': 'MASTERCARD', 'card_level': 'Black', 'bill_due_date': '2026-12-27', 'holder_name': null,
        },
        {'id': 'b1', 'institution': 'Banco do Brasil (Open Finance)', 'type': 'BANK', 'balance_cents': 20000},
      ],
      transactions: [
        {'id': 't1', 'account_id': 'a1', 'date': '2026-12-20T10:00:00Z', 'description': 'Salário', 'amount_cents': 300000, 'status': 'POSTED'},
        {'id': 't2', 'account_id': 'a1', 'date': '2026-12-19T10:00:00Z', 'description': 'Mercado', 'amount_cents': -20000, 'status': 'POSTED'},
        {'id': 't3', 'account_id': 'a2', 'date': '2026-12-18T10:00:00Z', 'description': 'Uber', 'amount_cents': -3000, 'status': 'POSTED'},
      ],
      bills: [
        {'id': 'f1', 'institution': 'Nubank', 'kind': 'cardInvoice', 'title': 'Fatura Nubank', 'due_date': '2026-12-27', 'amount_cents': 50000, 'paid': false},
      ],
      loans: const [],
      now: now,
      holderFallback: 'Thiago Rodrigues',
    );
    expect(banks.map((b) => b.bank.id), ['nubank', 'bb']);
    final nu = banks.first;
    expect(nu.demo, isFalse);
    expect(nu.balanceCents, 100000, reason: 'cartão não entra no saldo');
    expect(nu.candles, hasLength(91));
    expect(nu.candles.last.close, 100000);
    expect(nu.candles.last.open, 100000 - 300000);
    expect(nu.transactions, hasLength(3));
    expect(nu.bills.single.title, 'Fatura Nubank');
    final card = nu.cards.single;
    expect(card.name, 'Nubank Ultravioleta');
    expect(card.last4, '4417');
    expect(card.holderName, 'Thiago Rodrigues');
    expect(card.invoiceCents, 50000);
    expect(card.availableCents, 750000);
    expect(card.purchases.single.title, 'Uber');
  });
}
