import 'package:flutter/material.dart';

/// Instituição que pode ser conectada pelo Open Finance, com a cor que
/// representa o banco nos gráficos.
class BankInfo {
  const BankInfo(this.id, this.name, this.color, {this.short});

  final String id;
  final String name;
  final Color color;

  /// Nome curto para legendas (ex.: "BB").
  final String? short;

  String get label => short ?? name;

  /// Iniciais para o avatar (o app não usa logotipos de terceiros).
  String get initials {
    final words = name.split(' ').where((w) => w.isNotEmpty && w[0] == w[0].toUpperCase()).toList();
    return words.take(2).map((w) => w[0]).join();
  }

  /// Cor legível também no tema escuro (bancos de cor muito escura clareiam).
  Color colorOn(bool dark) {
    if (!dark) return color;
    return color.computeLuminance() < 0.06 ? Color.lerp(color, Colors.white, 0.55)! : color;
  }

  static const incentiva = BankInfo('incentiva', 'Incentiva BR', Color(0xFF0F5A43), short: 'Incentiva');

  /// Bancos disponíveis para conexão.
  static const all = <BankInfo>[
    BankInfo('nubank', 'Nubank', Color(0xFF820AD1)),
    BankInfo('bb', 'Banco do Brasil', Color(0xFFF2B700), short: 'BB'),
    BankInfo('santander', 'Santander', Color(0xFFEC0000)),
    BankInfo('bradesco', 'Bradesco', Color(0xFFF2776B)),
    BankInfo('itau', 'Itaú', Color(0xFFE35B00)),
    BankInfo('caixa', 'Caixa', Color(0xFF1F6FB8)),
    BankInfo('inter', 'Inter', Color(0xFFFFA02E)),
    BankInfo('c6', 'C6 Bank', Color(0xFF2B2B2B), short: 'C6'),
    BankInfo('mercadopago', 'Mercado Pago', Color(0xFF00A6E5)),
    BankInfo('picpay', 'PicPay', Color(0xFF21C25E)),
    BankInfo('pagbank', 'PagBank', Color(0xFF0BB8A9)),
    BankInfo('sicoob', 'Sicoob', Color(0xFF7DB61C)),
  ];

  /// Instituições fora da lista que chegaram pela sincronização real.
  static final Map<String, BankInfo> _extra = {};

  static BankInfo byId(String id) {
    if (id == incentiva.id) return incentiva;
    return all.where((b) => b.id == id).firstOrNull ?? _extra[id] ?? incentiva;
  }

  static const _aliases = <String, String>{
    'nubank': 'nubank',
    'nu pagamentos': 'nubank',
    'banco do brasil': 'bb',
    'santander': 'santander',
    'bradesco': 'bradesco',
    'itaú': 'itau',
    'itau': 'itau',
    'caixa': 'caixa',
    'inter': 'inter',
    'c6': 'c6',
    'mercado pago': 'mercadopago',
    'picpay': 'picpay',
    'pagbank': 'pagbank',
    'pagseguro': 'pagbank',
    'sicoob': 'sicoob',
  };

  /// Acha o banco pelo nome que o Open Finance devolve ("Nubank", "Banco do
  /// Brasil (Open Finance)", "Itaú Unibanco"...). Desconhecido vira um banco
  /// novo, cinza, com o próprio nome.
  static BankInfo match(String institution) {
    final n = institution.toLowerCase();
    for (final MapEntry(key: k, value: id) in _aliases.entries) {
      if (n.contains(k)) return byId(id);
    }
    final clean = institution.replaceAll(RegExp(r'\s*\(.*?\)'), '').trim();
    final id = clean.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '-');
    return _extra.putIfAbsent(id, () => BankInfo(id, clean.isEmpty ? 'Banco' : clean, const Color(0xFF6B7A74)));
  }
}

/// Tipo de movimentação num banco conectado.
enum BankTxKind {
  /// Dinheiro que entrou.
  income,

  /// Dinheiro que saiu.
  expense,

  /// Agendado: ainda não saiu da conta.
  scheduled,
}

class BankTx {
  const BankTx({
    required this.bankId,
    required this.date,
    required this.title,
    required this.category,
    required this.amountCents,
    required this.kind,
    this.accountId,
    this.installment,
  });

  final String bankId;

  /// Conta ou cartão de origem (para separar as compras de cada cartão).
  final String? accountId;

  /// Parcela no cartão, ex.: "3/10".
  final String? installment;
  final DateTime date;
  final String title;
  final String category;

  /// Sempre positivo. O sentido vem de [kind].
  final int amountCents;
  final BankTxKind kind;

  int get signedCents => kind == BankTxKind.income ? amountCents : -amountCents;
}

/// Empréstimo ou financiamento num banco conectado.
class Loan {
  const Loan({
    required this.bankId,
    required this.title,
    required this.contractedCents,
    required this.outstandingCents,
    required this.installmentCents,
    required this.installmentsLeft,
    required this.installmentsTotal,
    required this.monthlyRate,
  });

  final String bankId;
  final String title;
  final int contractedCents;
  final int outstandingCents;
  final int installmentCents;
  final int installmentsLeft;
  final int installmentsTotal;

  /// Taxa ao mês (ex.: 0,039 = 3,9% a.m.).
  final double monthlyRate;

  double get paidFraction => installmentsTotal == 0 ? 1 : 1 - installmentsLeft / installmentsTotal;
}

enum BillKind { cardInvoice, loanInstallment, utility, boleto }

extension BillKindInfo on BillKind {
  String get label => switch (this) {
        BillKind.cardInvoice => 'Fatura do cartão',
        BillKind.loanInstallment => 'Parcela de empréstimo',
        BillKind.utility => 'Conta de consumo',
        BillKind.boleto => 'Boleto',
      };
}

/// Conta a pagar (fatura, parcela, luz, boleto...).
class Bill {
  Bill({
    required this.id,
    required this.bankId,
    required this.title,
    required this.amountCents,
    required this.dueDate,
    required this.kind,
    this.paid = false,
  });

  final String id;
  final String bankId;
  final String title;
  final int amountCents;
  final DateTime dueDate;
  final BillKind kind;
  bool paid;
}

/// Saldo de um banco num dia (para as velas).
class DayCandle {
  const DayCandle({required this.day, required this.open, required this.high, required this.low, required this.close});

  final DateTime day;
  final int open;
  final int high;
  final int low;
  final int close;

  bool get up => close >= open;
}

/// Cartão de crédito de um banco conectado.
class CardAccount {
  const CardAccount({
    required this.id,
    required this.bankId,
    required this.name,
    required this.last4,
    required this.holderName,
    required this.limitCents,
    required this.availableCents,
    required this.invoiceCents,
    this.brand,
    this.level,
    this.dueDate,
    this.closeDate,
    this.purchases = const [],
  });

  final String id;
  final String bankId;

  /// Nome do produto, ex.: "Nubank Ultravioleta".
  final String name;
  final String last4;

  /// Nome impresso no cartão (o titular da conta).
  final String holderName;

  /// Bandeira em texto (VISA, MASTERCARD, ELO...). Mostrada como texto, sem logotipo.
  final String? brand;

  /// Categoria, ex.: "Platinum", "Black".
  final String? level;

  final int limitCents;
  final int availableCents;

  /// Fatura atual (em aberto).
  final int invoiceCents;
  final DateTime? dueDate;
  final DateTime? closeDate;

  /// Compras recentes, da mais nova para a mais antiga.
  final List<BankTx> purchases;

  int get usedCents => (limitCents - availableCents).clamp(0, limitCents);
  double get usedFraction => limitCents <= 0 ? 0 : usedCents / limitCents;
  BankInfo get bank => BankInfo.byId(bankId);
}

/// Um banco conectado e tudo o que veio dele.
class LinkedBank {
  LinkedBank({
    required this.bank,
    required this.connectedAt,
    required this.consentMonths,
    required this.balanceCents,
    required this.transactions,
    required this.loans,
    required this.bills,
    required this.candles,
    this.cards = const [],
    this.demo = true,
  });

  /// Cartões de crédito deste banco.
  final List<CardAccount> cards;

  final BankInfo bank;
  final DateTime connectedAt;
  final int consentMonths;
  final int balanceCents;
  final List<BankTx> transactions;
  final List<Loan> loans;
  final List<Bill> bills;

  /// Um candle por dia, do mais antigo ao mais recente.
  final List<DayCandle> candles;

  /// true enquanto os dados são de demonstração (antes da integração real).
  final bool demo;

  DateTime get consentUntil => DateTime(connectedAt.year, connectedAt.month + consentMonths, connectedAt.day);

  int sumSince(BankTxKind kind, DateTime since) => transactions
      .where((t) => t.kind == kind && !t.date.isBefore(since))
      .fold(0, (s, t) => s + t.amountCents);

  int get scheduledCents =>
      transactions.where((t) => t.kind == BankTxKind.scheduled).fold(0, (s, t) => s + t.amountCents);

  int get loanDebtCents => loans.fold(0, (s, l) => s + l.outstandingCents);
}

/// Categorias do Open Finance (vêm em inglês da Pluggy) em português.
abstract final class Categories {
  static const _pt = <String, String>{
    'same person transfer': 'Entre suas contas',
    'transfers': 'Transferências',
    'transfer - pix': 'Pix',
    'transfer - ted': 'TED',
    'credit card payment': 'Pagamento do cartão',
    'digital services': 'Serviços digitais',
    'tax on financial operations': 'IOF e impostos',
    'non-recurring income': 'Entradas avulsas',
    'groceries': 'Mercado',
    'taxi and ride-hailing': 'Transporte por app',
    'late payment and overdraft costs': 'Juros e multas',
    'interests charged': 'Juros',
    'food and drinks': 'Comida e bebida',
    'eating out': 'Restaurantes',
    'food delivery': 'Delivery',
    'cashback': 'Estornos e cashback',
    'shopping': 'Compras',
    'parking': 'Estacionamento',
    'gas stations': 'Combustível',
    'automotive': 'Veículo',
    'university': 'Educação',
    'education': 'Educação',
    'electronics': 'Eletrônicos',
    'salary': 'Salário',
    'income': 'Entradas',
    'investments': 'Investimentos',
    'health': 'Saúde',
    'pharmacy': 'Farmácia',
    'leisure': 'Lazer',
    'streaming': 'Streaming',
    'housing': 'Moradia',
    'rent': 'Aluguel',
    'utilities': 'Contas da casa',
    'telecommunications': 'Telefone e internet',
    'insurance': 'Seguros',
    'travel': 'Viagem',
    'gambling': 'Apostas',
  };

  static String pt(String? raw) {
    if (raw == null || raw.isEmpty) return 'Outros';
    return _pt[raw.toLowerCase()] ?? raw;
  }

  /// "Pix enviado|POSTO LINHA VERDE LTDA" -> "Pix enviado · Posto Linha Verde Ltda".
  static String description(String raw) {
    final parts = raw.split('|').map((p) => p.trim()).where((p) => p.isNotEmpty).toList();
    String fix(String p) {
      final letters = p.replaceAll(RegExp(r'[^A-Za-zÀ-ÿ]'), '');
      if (letters.length < 4 || letters != letters.toUpperCase()) return p;
      return p
          .toLowerCase()
          .split(RegExp(r'\s+'))
          .map((w) => w.length <= 2 && w != 'sa' ? w : (w.isEmpty ? w : w[0].toUpperCase() + w.substring(1)))
          .join(' ')
          .replaceAll(RegExp(r'\s+\.$'), '');
    }

    return parts.map(fix).join(' · ');
  }
}
