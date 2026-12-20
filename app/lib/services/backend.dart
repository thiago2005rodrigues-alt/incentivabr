import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:supabase_flutter/supabase_flutter.dart';

import '../data/open_finance.dart';
import '../domain/cpf.dart';

/// Quem está usando o app. O CPF nunca vem do servidor: só os 2 últimos dígitos.
class Account {
  const Account({required this.id, required this.fullName, required this.email, required this.cpfLast2, this.isOwner = false});

  final String id;
  final String fullName;
  final String email;
  final String cpfLast2;

  /// Dono do app: único com a sincronização real dos bancos liberada.
  final bool isOwner;

  String get firstName => fullName.trim().split(RegExp(r'\s+')).first;

  /// "***.***.***-09": nada além dos 2 últimos dígitos.
  String get cpfMasked => '***.***.***-$cpfLast2';
}

/// Resultado de cadastro/entrada: a conta, ou uma mensagem para a pessoa.
class AuthResult {
  const AuthResult.ok(Account this.account) : error = null;
  const AuthResult.fail(String this.error) : account = null;

  final Account? account;
  final String? error;
  bool get ok => account != null;
}

/// Resultado da sincronização com o Open Finance.
class SyncResult {
  const SyncResult({required this.ok, required this.message, this.banks = const []});

  final bool ok;
  final String message;
  final List<LinkedBank> banks;
}

/// Situação da conexão real (Meu Pluggy) do dono.
class ConnectionStatus {
  const ConnectionStatus({required this.configured, required this.connections, this.lastSyncAt, this.lastOk, this.lastMessage, this.error});

  final bool configured;
  final int connections;
  final DateTime? lastSyncAt;
  final bool? lastOk;
  final String? lastMessage;

  /// Não deu para perguntar ao servidor.
  final String? error;
}

/// Fronteira com o servidor. O app só conhece esta interface; os testes usam
/// [OfflineBackend] e a versão publicada usa [SupabaseBackend].
abstract class Backend {
  bool get online;

  /// Há uma sessão salva no aparelho (sem ir à rede)?
  bool get hasSession;
  Account? get current;

  Future<Account?> restore();
  Future<AuthResult> signUp({required String name, required String email, required String cpf, required String password});
  Future<AuthResult> signIn({required String login, required String password});
  Future<void> signOut();

  /// Pede ao servidor para buscar os dados novos dos bancos e devolve o que ficou salvo.
  Future<SyncResult> syncBanks({required DateTime now});

  /// Lê os dados já sincronizados (sem chamar os bancos).
  Future<SyncResult> loadBanks({required DateTime now});

  Future<void> markBillPaid(String billId);

  /// Pergunta ao servidor se a conexão real está configurada e quando sincronizou.
  Future<ConnectionStatus> connectionStatus();
}

/// Sem servidor (testes e "explorar sem conta").
class OfflineBackend implements Backend {
  const OfflineBackend();

  @override
  bool get online => false;
  @override
  bool get hasSession => false;
  @override
  Account? get current => null;
  @override
  Future<Account?> restore() async => null;
  @override
  Future<AuthResult> signUp({required String name, required String email, required String cpf, required String password}) async =>
      const AuthResult.fail('Sem conexão com o servidor nesta versão.');
  @override
  Future<AuthResult> signIn({required String login, required String password}) async =>
      const AuthResult.fail('Sem conexão com o servidor nesta versão.');
  @override
  Future<void> signOut() async {}
  @override
  Future<SyncResult> syncBanks({required DateTime now}) async => const SyncResult(ok: false, message: 'Sem servidor.');
  @override
  Future<SyncResult> loadBanks({required DateTime now}) async => const SyncResult(ok: false, message: 'Sem servidor.');
  @override
  Future<void> markBillPaid(String billId) async {}
  @override
  Future<ConnectionStatus> connectionStatus() async =>
      const ConnectionStatus(configured: false, connections: 0, error: 'Sem servidor.');
}

/// Supabase: Auth (e-mail + senha), perfil com CPF protegido e as tabelas
/// bank_* preenchidas pela função pluggy-sync.
class SupabaseBackend implements Backend {
  SupabaseBackend._();

  /// Chaves públicas do projeto (a chave publicável pode ficar no app; quem
  /// protege os dados é o RLS do banco).
  static const url = 'https://vgzqamlqdodfqswgljei.supabase.co';
  static const publishableKey = 'sb_publishable_x0Y3sZVEYVZUYMbLvnRfzQ_UE9dASvQ';

  static Future<SupabaseBackend> init() async {
    await Supabase.initialize(url: url, anonKey: publishableKey);
    return SupabaseBackend._();
  }

  SupabaseClient get _db => Supabase.instance.client;
  Account? _current;

  @override
  bool get online => true;
  @override
  bool get hasSession => _db.auth.currentSession != null;
  @override
  Account? get current => _current;

  Future<Account?> _loadProfile() async {
    final user = _db.auth.currentUser;
    if (user == null) return _current = null;
    final row = await _db.from('profiles').select('full_name, cpf_last2, is_owner').eq('id', user.id).maybeSingle();
    if (row == null) return _current = null;
    return _current = Account(
      id: user.id,
      fullName: row['full_name'] as String,
      email: user.email ?? '',
      cpfLast2: row['cpf_last2'] as String,
      isOwner: row['is_owner'] as bool? ?? false,
    );
  }

  @override
  Future<Account?> restore() async {
    try {
      if (_db.auth.currentSession == null) return null;
      return await _loadProfile();
    } catch (_) {
      return null;
    }
  }

  Future<AuthResult> _call(Map<String, String> body) async {
    try {
      final r = await http
          .post(
            Uri.parse('$url/functions/v1/conta'),
            headers: {'Content-Type': 'application/json', 'apikey': publishableKey},
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 20));
      final data = jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>;
      final session = data['session'] as Map<String, dynamic>?;
      if (r.statusCode != 200 || session == null) {
        return AuthResult.fail(data['erro'] as String? ?? 'Não foi possível entrar agora.');
      }
      await _db.auth.setSession(session['refresh_token'] as String);
      final acc = await _loadProfile();
      return acc == null ? const AuthResult.fail('Conta sem perfil. Fale com o suporte.') : AuthResult.ok(acc);
    } catch (_) {
      return const AuthResult.fail('Sem conexão. Confira sua internet e tente de novo.');
    }
  }

  @override
  Future<AuthResult> signUp({required String name, required String email, required String cpf, required String password}) =>
      _call({'action': 'cadastrar', 'nome': name, 'email': email, 'cpf': Cpf.digits(cpf), 'senha': password});

  @override
  Future<AuthResult> signIn({required String login, required String password}) => _call({
        'action': 'entrar',
        'login': login.contains('@') ? login.trim() : Cpf.digits(login),
        'senha': password,
      });

  @override
  Future<void> signOut() async {
    _current = null;
    try {
      await _db.auth.signOut();
    } catch (_) {}
  }

  @override
  Future<SyncResult> syncBanks({required DateTime now}) async {
    try {
      final r = await _db.functions.invoke('pluggy-sync');
      final data = r.data as Map<String, dynamic>? ?? const {};
      final loaded = await loadBanks(now: now);
      return SyncResult(ok: true, message: data['mensagem'] as String? ?? 'Bancos atualizados.', banks: loaded.banks);
    } on FunctionException catch (e) {
      final d = e.details;
      final msg = d is Map ? (d['erro'] as String? ?? 'Falha na sincronização.') : 'Falha na sincronização.';
      return SyncResult(ok: false, message: msg);
    } catch (_) {
      return const SyncResult(ok: false, message: 'Sem conexão. Tente de novo.');
    }
  }

  @override
  Future<SyncResult> loadBanks({required DateTime now}) async {
    try {
      final since = now.subtract(const Duration(days: 91)).toIso8601String();
      final results = await Future.wait<List<Map<String, dynamic>>>([
        _db.from('bank_accounts').select(),
        _db.from('bank_transactions').select().gte('date', since).order('date', ascending: false).limit(5000),
        _db.from('bank_bills').select(),
        _db.from('bank_loans').select(),
      ]);
      final banks = RealBanks.build(
        accounts: results[0],
        transactions: results[1],
        bills: results[2],
        loans: results[3],
        now: now,
        holderFallback: _current?.fullName ?? 'Titular',
      );
      return SyncResult(ok: true, message: 'ok', banks: banks);
    } catch (_) {
      return const SyncResult(ok: false, message: 'Não deu para ler os bancos agora.');
    }
  }

  @override
  Future<void> markBillPaid(String billId) async {
    try {
      await _db.from('bank_bills').update({'paid': true}).eq('id', billId);
    } catch (_) {}
  }

  @override
  Future<ConnectionStatus> connectionStatus() async {
    try {
      final r = await _db.functions.invoke('pluggy-sync', body: {'action': 'status'});
      final d = r.data as Map<String, dynamic>;
      final last = d['ultima'] as Map<String, dynamic>?;
      return ConnectionStatus(
        configured: d['configurado'] as bool? ?? false,
        connections: (d['conexoes'] as num?)?.toInt() ?? 0,
        lastSyncAt: last?['finished_at'] != null ? DateTime.parse(last!['finished_at'] as String).toLocal() : null,
        lastOk: last?['ok'] as bool?,
        lastMessage: last?['message'] as String?,
      );
    } on FunctionException catch (e) {
      final d = e.details;
      return ConnectionStatus(configured: false, connections: 0, error: d is Map ? d['erro'] as String? : 'Falha ao consultar.');
    } catch (_) {
      return const ConnectionStatus(configured: false, connections: 0, error: 'Sem conexão.');
    }
  }
}

/// Monta os bancos do app a partir das linhas sincronizadas (puro, testável).
abstract final class RealBanks {
  static List<LinkedBank> build({
    required List<Map<String, dynamic>> accounts,
    required List<Map<String, dynamic>> transactions,
    required List<Map<String, dynamic>> bills,
    required List<Map<String, dynamic>> loans,
    required DateTime now,
    String holderFallback = 'Titular',
    int days = 90,
  }) {
    final today = DateTime(now.year, now.month, now.day);
    final byInstitution = <String, List<Map<String, dynamic>>>{};
    for (final a in accounts) {
      byInstitution.putIfAbsent(a['institution'] as String, () => []).add(a);
    }
    final out = <LinkedBank>[];
    for (final MapEntry(key: inst, value: accs) in byInstitution.entries) {
      final bank = BankInfo.match(inst);
      final ids = {for (final a in accs) a['id'] as String};
      final checkingIds = {for (final a in accs) if (a['type'] != 'CREDIT') a['id'] as String};
      final balance = accs.where((a) => a['type'] != 'CREDIT').fold<int>(0, (s, a) => s + (a['balance_cents'] as num).toInt());

      final txs = <BankTx>[];
      for (final t in transactions) {
        if (!ids.contains(t['account_id'])) continue;
        final amount = (t['amount_cents'] as num).toInt();
        final date = DateTime.parse(t['date'] as String).toLocal();
        final pending = t['status'] == 'PENDING' && date.isAfter(now);
        txs.add(BankTx(
          bankId: bank.id,
          accountId: t['account_id'] as String,
          date: date,
          title: Categories.description(t['description'] as String),
          category: Categories.pt(t['category'] as String?),
          amountCents: amount.abs(),
          kind: pending ? BankTxKind.scheduled : (amount >= 0 ? BankTxKind.income : BankTxKind.expense),
          installment: t['installment_text'] as String?,
        ));
      }
      txs.sort((a, b) => b.date.compareTo(a.date));

      // Velas: saldo de fim de dia reconstruído para trás a partir do saldo atual
      // (só conta corrente/poupança; o cartão vira dívida, não saldo).
      final netByDay = <DateTime, int>{};
      for (final t in transactions) {
        if (!checkingIds.contains(t['account_id'])) continue;
        final d = DateTime.parse(t['date'] as String).toLocal();
        final key = DateTime(d.year, d.month, d.day);
        if (key.isAfter(today)) continue;
        netByDay[key] = (netByDay[key] ?? 0) + (t['amount_cents'] as num).toInt();
      }
      final candles = <DayCandle>[];
      var close = balance;
      for (var i = 0; i <= days; i++) {
        final day = today.subtract(Duration(days: i));
        final net = netByDay[day] ?? 0;
        final open = close - net;
        candles.add(DayCandle(
          day: day,
          open: open,
          high: open > close ? open : close,
          low: open < close ? open : close,
          close: close,
        ));
        close = open;
      }

      final myBills = [
        for (final b in bills)
          if (b['institution'] == inst)
            Bill(
              id: b['id'] as String,
              bankId: bank.id,
              title: b['title'] as String,
              amountCents: (b['amount_cents'] as num).toInt(),
              dueDate: DateTime.parse(b['due_date'] as String),
              kind: BillKind.values.firstWhere((k) => k.name == b['kind'], orElse: () => BillKind.boleto),
              paid: b['paid'] as bool? ?? false,
            ),
      ];
      final myLoans = [
        for (final l in loans)
          if (l['institution'] == inst)
            Loan(
              bankId: bank.id,
              title: l['title'] as String,
              contractedCents: (l['contracted_cents'] as num).toInt(),
              outstandingCents: (l['outstanding_cents'] as num).toInt(),
              installmentCents: (l['installment_cents'] as num).toInt(),
              installmentsLeft: (l['installments_left'] as num).toInt(),
              installmentsTotal: (l['installments_total'] as num).toInt(),
              monthlyRate: (l['monthly_rate'] as num).toDouble(),
            ),
      ];

      DateTime? date(Object? v) => v == null ? null : DateTime.parse(v as String);
      final cards = [
        for (final a in accs)
          if (a['type'] == 'CREDIT')
            () {
              final invoice = ((a['balance_cents'] as num?) ?? 0).toInt().abs();
              final limit = ((a['credit_limit_cents'] as num?) ?? 0).toInt();
              final masked = (a['number_masked'] as String?) ?? '';
              final digits = masked.replaceAll(RegExp(r'\D'), '');
              return CardAccount(
                id: a['id'] as String,
                bankId: bank.id,
                name: (a['name'] as String?) ?? 'Cartão ${bank.label}',
                last4: digits.length >= 4 ? digits.substring(digits.length - 4) : '••••',
                holderName: (a['holder_name'] as String?) ?? holderFallback,
                brand: a['card_brand'] as String?,
                level: a['card_level'] as String?,
                limitCents: limit,
                availableCents: ((a['available_limit_cents'] as num?)?.toInt() ?? (limit - invoice)).clamp(0, limit > 0 ? limit : 1 << 40),
                invoiceCents: invoice,
                dueDate: date(a['bill_due_date']),
                closeDate: date(a['bill_close_date']),
                purchases: [for (final t in txs) if (t.accountId == a['id'] && t.kind == BankTxKind.expense) t],
              );
            }(),
      ];

      out.add(LinkedBank(
        cards: cards,
        bank: bank,
        connectedAt: now,
        consentMonths: 12,
        balanceCents: balance,
        transactions: txs,
        loans: myLoans,
        bills: myBills,
        candles: candles.reversed.toList(),
        demo: false,
      ));
    }
    out.sort((a, b) => b.balanceCents.compareTo(a.balanceCents));
    return out;
  }
}
