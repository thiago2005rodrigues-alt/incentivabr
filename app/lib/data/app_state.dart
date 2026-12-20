import 'package:flutter/widgets.dart';

import '../domain/money.dart';
import '../services/backend.dart';
import '../services/prefs.dart';
import '../domain/reminders.dart';
import '../domain/release_curve.dart';
import '../theme/tokens.dart';
import 'bank_source.dart';
import 'models.dart';
import 'open_finance.dart';

/// Estado do mockup. Tudo em memória, sem rede.
/// Na fase 2 vira um repositório que conversa com a API Incentiva.
class AppState extends ChangeNotifier {
  /// Conta nova (R\$ 500 do primeiro depósito, sem missões nem investimentos).
  /// Com [demo] true, carrega a conta de demonstração usada nos testes.
  AppState({DateTime? now, this.demo = false}) : now = now ?? DateTime.now() {
    demo ? _seedDemo() : _seedNewAccount();
  }

  final DateTime now;
  final bool demo;

  /// Menor valor que dá para travar numa missão (R\$ 20).
  static const minLockCents = 2000;

  // ----------------------------------------------------------------- Conta

  /// Servidor (Supabase na versão publicada; offline nos testes).
  Backend backend = const OfflineBackend();

  /// Quem entrou. Nulo = explorando sem conta (modo visitante).
  Account? account;

  bool get signedIn => account != null;
  bool get isOwner => account?.isOwner ?? false;

  String get userName => account?.firstName ?? (demo ? 'Ana' : 'visitante');
  String get userFullName => account?.fullName ?? (demo ? 'Ana Beatriz Souza' : 'Visitante');
  String get userCpfMasked => account?.cpfMasked ?? '***.***.***-**';
  String get userInitials {
    final parts = userFullName.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'IB';
    return (parts.first[0] + (parts.length > 1 ? parts.last[0] : '')).toUpperCase();
  }

  /// A conta de pagamento ainda não existe de verdade: texto neutro.
  final String partnerName = 'instituição parceira autorizada pelo Banco Central';

  /// Entrou (cadastro ou login): começa uma conta nova e carrega os bancos reais.
  Future<void> onSignedIn(Account acc) async {
    _resetLocal();
    account = acc;
    notifyListeners();
    if (acc.isOwner) {
      await loadRealBanks();
      _autoSync();
    }
  }

  /// Sincroniza sozinho ao entrar se a última sincronização tem mais de 6 horas.
  Future<void> _autoSync() async {
    final st = await refreshConnectionStatus();
    final last = st.lastSyncAt;
    if (st.configured && (last == null || DateTime.now().difference(last) > const Duration(hours: 6))) {
      await syncRealBanks();
    }
  }

  // ------------------------------------------------------------ Cartões

  /// Cartões escondidos do painel (escolha da pessoa, guardada no aparelho).
  final Set<String> hiddenCardIds = {};

  List<CardAccount> get allCards => [for (final b in linkedBanks) ...b.cards];
  List<CardAccount> get shownCards => allCards.where((c) => !hiddenCardIds.contains(c.id)).toList();

  void setCardShown(String cardId, bool shown) {
    shown ? hiddenCardIds.remove(cardId) : hiddenCardIds.add(cardId);
    Prefs.saveHiddenCards(hiddenCardIds);
    notifyListeners();
  }

  // ------------------------------------------------- Status da conexão real

  ConnectionStatus? connStatus;

  Future<ConnectionStatus> refreshConnectionStatus() async {
    final st = await backend.connectionStatus();
    connStatus = st;
    if (st.lastSyncAt != null && (lastSyncAt == null || st.lastSyncAt!.isAfter(lastSyncAt!))) {
      lastSyncAt = st.lastSyncAt;
      lastSyncMessage ??= st.lastMessage;
    }
    notifyListeners();
    return st;
  }

  /// Sai da conta e volta ao estado de conta nova.
  Future<void> signOut() async {
    await backend.signOut();
    account = null;
    _resetLocal();
    notifyListeners();
  }

  void _resetLocal() {
    missions.clear();
    transactions.clear();
    investments.clear();
    avoided.clear();
    linkedBanks.clear();
    lastSyncMessage = null;
    lastSyncAt = null;
    connStatus = null;
    _seedNewAccount();
  }

  // -------------------------------------------------- Sincronização real

  bool syncing = false;
  String? lastSyncMessage;
  DateTime? lastSyncAt;

  /// Há bancos reais (vindos do Open Finance) carregados?
  bool get hasRealBanks => linkedBanks.any((b) => !b.demo);

  void _setRealBanks(List<LinkedBank> banks) {
    linkedBanks
      ..removeWhere((b) => !b.demo || banks.any((r) => r.bank.id == b.bank.id))
      ..insertAll(0, banks);
  }

  /// Lê o que já foi sincronizado (rápido, sem chamar os bancos).
  Future<void> loadRealBanks() async {
    final r = await backend.loadBanks(now: now);
    if (r.ok && r.banks.isNotEmpty) {
      _setRealBanks(r.banks);
      notifyListeners();
    }
  }

  /// Busca dados novos nos bancos (Meu Pluggy) e atualiza os gráficos.
  Future<SyncResult> syncRealBanks() async {
    if (syncing) return const SyncResult(ok: false, message: 'Já estou sincronizando.');
    syncing = true;
    notifyListeners();
    final r = await backend.syncBanks(now: now);
    syncing = false;
    lastSyncMessage = r.message;
    if (r.ok) {
      lastSyncAt = DateTime.now();
      _setRealBanks(r.banks);
      connStatus = await backend.connectionStatus();
    }
    notifyListeners();
    return r;
  }

  int balanceCents = 124890;
  bool hideValues = false;

  /// Tema escolhido: 'auto' segue o sistema; ou o id de uma [Palette].
  String themeId = 'auto';

  /// Mostrar a animação de abertura ao entrar. Os testes desligam.
  bool showIntro = true;

  /// Som da abertura (a pessoa pode silenciar no perfil).
  bool introSound = true;

  /// Gastos que a pessoa decidiu não fazer depois da pausa. Só conta o que aconteceu.
  final List<AvoidedSpend> avoided = [];

  /// Posições em investimentos (mockup). Na fase 2 vem do parceiro.
  final List<Investment> investments = [];

  /// Meses seguidos com pelo menos um aporte.
  int investStreakMonths = 4;

  /// Meta mensal de aporte que a pessoa definiu.
  int monthlyInvestGoalCents = 20000;

  /// Quanto já aportou neste mês.
  int investedThisMonthCents = 15000;

  /// Limite por Pix entre 20h e 6h (regra padrão do Banco Central para pessoa física).
  static const nightPixLimitCents = 100000;

  /// Teto de segurança por Pix no mockup.
  static const maxPixCents = 5000000;

  static const products = <InvestProduct>[
    InvestProduct(
      id: 'reserva',
      kind: InvestKind.reserva,
      name: 'Reserva de emergência',
      description: 'CDB com liquidez diária. Para imprevistos, sem susto.',
      liquidity: 'Resgate todo dia',
      risk: 1,
      exampleYearlyRate: 0.10,
      minCents: 100,
      goodFor: 'Ter de 3 a 6 meses de gastos guardados',
    ),
    InvestProduct(
      id: 'selic',
      kind: InvestKind.tesouroSelic,
      name: 'Tesouro Selic',
      description: 'Título público que acompanha a taxa básica de juros.',
      liquidity: 'Resgate em 1 dia útil',
      risk: 1,
      exampleYearlyRate: 0.10,
      minCents: 3000,
      goodFor: 'Objetivos de curto e médio prazo',
    ),
    InvestProduct(
      id: 'cdb',
      kind: InvestKind.cdb,
      name: 'CDB 2 anos',
      description: 'Rende mais por deixar o dinheiro parado até o vencimento.',
      liquidity: 'No vencimento',
      risk: 1,
      exampleYearlyRate: 0.11,
      minCents: 10000,
      goodFor: 'Dinheiro que não vai ser usado em 2 anos',
    ),
    InvestProduct(
      id: 'ipca',
      kind: InvestKind.tesouroIpca,
      name: 'Tesouro IPCA+',
      description: 'Protege da inflação. Ideal para a aposentadoria.',
      liquidity: 'Melhor no vencimento',
      risk: 2,
      exampleYearlyRate: 0.115,
      minCents: 3000,
      goodFor: 'Futuro de longo prazo',
    ),
    InvestProduct(
      id: 'cofrinho',
      kind: InvestKind.cofrinho,
      name: 'Cofrinho com objetivo',
      description: 'Separe dinheiro para um sonho: viagem, curso, moto.',
      liquidity: 'Resgate todo dia',
      risk: 1,
      exampleYearlyRate: 0.10,
      minCents: 100,
      goodFor: 'Sonhos com nome e data',
    ),
  ];
  bool healthConsent = true;
  final Map<VerificationSource, bool> connections = {
    VerificationSource.appleSaude: true,
    VerificationSource.healthConnect: false,
    VerificationSource.strava: false,
  };

  final List<Mission> missions = [];
  final List<Transaction> transactions = [];
  int _nextId = 10;

  static const templates = <MissionTemplate>[
    MissionTemplate(
      category: MissionCategory.corpo,
      title: 'Correr 5 km',
      goal: '5 km em uma corrida',
      unit: 'corrida',
      source: VerificationSource.appleSaude,
    ),
    MissionTemplate(
      category: MissionCategory.corpo,
      title: 'Caminhar 8 mil passos',
      goal: '8.000 passos no dia',
      unit: 'dia',
      source: VerificationSource.appleSaude,
    ),
    MissionTemplate(
      category: MissionCategory.corpo,
      title: 'Treinar 30 minutos',
      goal: '30 min de treino registrado',
      unit: 'treino',
      source: VerificationSource.appleSaude,
    ),
    MissionTemplate(
      category: MissionCategory.mente,
      title: 'Meditar 10 minutos',
      goal: '10 min de mindfulness',
      unit: 'sessão',
      source: VerificationSource.appleSaude,
    ),
    MissionTemplate(
      category: MissionCategory.mente,
      title: 'Dormir 7 horas',
      goal: '7 h de sono registradas',
      unit: 'noite',
      source: VerificationSource.appleSaude,
    ),
    MissionTemplate(
      category: MissionCategory.mente,
      title: 'Check-in de humor',
      goal: 'Responder como você está hoje',
      unit: 'dia',
      source: VerificationSource.checkin,
    ),
    MissionTemplate(
      category: MissionCategory.habito,
      title: 'Um dia sem cigarro',
      goal: 'Passar o dia sem fumar',
      unit: 'dia',
      source: VerificationSource.checkin,
      habit: HabitKind.cigarro,
    ),
    MissionTemplate(
      category: MissionCategory.habito,
      title: 'Fumar menos que ontem',
      goal: 'Menos cigarros do que no dia anterior',
      unit: 'dia',
      source: VerificationSource.checkin,
      habit: HabitKind.cigarro,
    ),
    MissionTemplate(
      category: MissionCategory.habito,
      title: 'Semana sem gastar com cigarro',
      goal: 'Nenhum Pix com o motivo Cigarro em 7 dias',
      unit: 'semana',
      source: VerificationSource.incentiva,
      habit: HabitKind.cigarro,
    ),
    MissionTemplate(
      category: MissionCategory.habito,
      title: 'Semana sem apostas',
      goal: 'Nenhum Pix com o motivo Apostas em 7 dias',
      unit: 'semana',
      source: VerificationSource.incentiva,
      habit: HabitKind.apostas,
    ),
    MissionTemplate(
      category: MissionCategory.habito,
      title: 'Sem álcool por 7 dias',
      goal: 'Passar o dia sem beber',
      unit: 'dia',
      source: VerificationSource.checkin,
      habit: HabitKind.bebida,
    ),
    MissionTemplate(
      category: MissionCategory.bolso,
      title: 'Guardar R\$ 50 por semana',
      goal: 'Transferir R\$ 50 para a reserva',
      unit: 'semana',
      source: VerificationSource.incentiva,
    ),
    MissionTemplate(
      category: MissionCategory.bolso,
      title: '7 dias sem delivery',
      goal: 'Nenhuma compra em apps de delivery',
      unit: 'semana',
      source: VerificationSource.incentiva,
      habit: HabitKind.delivery,
    ),
  ];

  static const contacts = <PixContact>[
    PixContact(name: 'Carlos Lima', key: 'carlos.lima@email.com', bank: 'Nubank'),
    PixContact(name: 'Mercado Bom Preço', key: '12.345.678/0001-90', bank: 'Itaú'),
    PixContact(name: 'Juliana Rocha', key: '(11) 9****-2231', bank: 'Inter'),
    PixContact(name: 'Academia Ritmo', key: 'pix@academiaritmo.com.br', bank: 'Banco do Brasil'),
  ];

  List<Mission> get activeMissions => missions.where((m) => !m.closed && !m.finished).toList();
  List<Mission> get doneMissions => missions.where((m) => m.closed || m.finished).toList();

  int get lockedTotalCents =>
      activeMissions.fold(0, (sum, m) => sum + m.stillLockedCents);
  int get releasedAvailableCents =>
      missions.where((m) => !m.closed).fold(0, (sum, m) => sum + m.availableToWithdrawCents);
  int get releasedAllTimeCents => missions.fold(0, (sum, m) => sum + m.releasedCents);

  Mission byId(String id) => missions.firstWhere((m) => m.id == id);

  /// Modelo de missão pelo título (usado nas sugestões da pausa do Pix).
  /// Gasto diário típico com o hábito (para estimar a economia). A pessoa pode mudar.
  static int defaultHabitCost(HabitKind? h) => switch (h) {
        HabitKind.cigarro => 1200,
        HabitKind.apostas => 2000,
        HabitKind.bebida => 1500,
        HabitKind.delivery => 3500,
        null => 0,
      };

  MissionTemplate? templateByTitle(String title) {
    for (final t in templates) {
      if (t.title == title) return t;
    }
    return null;
  }

  void setTheme(String id) {
    if (id != 'auto' && Palettes.all.every((p) => p.id != id)) return;
    themeId = id;
    notifyListeners();
  }

  void setIntroSound(bool v) {
    introSound = v;
    notifyListeners();
  }

  /// Total que a pessoa segurou depois da pausa.
  int get avoidedTotalCents => avoided.fold(0, (sum, a) => sum + a.cents);

  /// Registra um gasto que a pessoa decidiu não fazer.
  void registerAvoided(SpendReason reason, int cents) {
    if (cents <= 0) return;
    avoided.insert(0, AvoidedSpend(reason: reason, cents: cents, date: DateTime.now()));
    notifyListeners();
  }

  /// Recaída em missão de hábito: a sequência volta para a base e o dinheiro
  /// continua da pessoa. Sem multa e sem julgamento.
  bool registerSlip(String missionId) {
    final m = byId(missionId);
    if (m.closed || m.finished) return false;
    m.streak = 0;
    m.history.insert(
      0,
      StageLog(date: DateTime.now(), releasedCents: 0, detail: 'Recaída registrada. Recomeçar vale.'),
    );
    notifyListeners();
    return true;
  }

  // ------------------------------------------------------------ Open Finance

  /// Bancos conectados pelo Open Finance.
  final List<LinkedBank> linkedBanks = [];

  /// Fonte dos dados dos bancos. Trocar por um agregador real na fase 2.
  BankSource bankSource = const DemoBankSource();

  bool isLinked(String bankId) => linkedBanks.any((b) => b.bank.id == bankId);

  LinkedBank? linked(String bankId) => linkedBanks.where((b) => b.bank.id == bankId).firstOrNull;

  /// Conecta um banco (após o consentimento). Devolve false se já estiver conectado.
  bool connectBank(String bankId, {int consentMonths = 12}) {
    if (isLinked(bankId) || consentMonths < 1 || consentMonths > 12) return false;
    final info = BankInfo.byId(bankId);
    if (info.id == BankInfo.incentiva.id) return false;
    linkedBanks.add(bankSource.fetch(info, now: now, consentMonths: consentMonths, holderName: userFullName));
    notifyListeners();
    return true;
  }

  /// Cancela o consentimento e apaga os dados daquele banco do aparelho.
  void disconnectBank(String bankId) {
    linkedBanks.removeWhere((b) => b.bank.id == bankId);
    notifyListeners();
  }

  /// Saldo somado de todos os bancos conectados + a conta Incentiva.
  int get consolidatedBalanceCents => balanceCents + linkedBanks.fold(0, (s, b) => s + b.balanceCents);

  /// Todas as contas a pagar dos bancos conectados.
  List<Bill> get allBills => [for (final b in linkedBanks) ...b.bills];

  /// Contas que aparecem na central de avisos, por prioridade.
  List<Bill> get alerts => Reminders.prioritized(allBills, now);

  /// Contas com aviso urgente (atrasadas ou vencendo hoje).
  int get urgentAlertCount => alerts.where((b) => Reminders.daysUntil(b, now) <= 0).length;

  int get loanDebtCents => linkedBanks.fold(0, (s, b) => s + b.loanDebtCents);

  int get monthlyLoanInstallmentsCents =>
      linkedBanks.expand((b) => b.loans).fold(0, (s, l) => s + l.installmentCents);

  /// Marca uma conta como paga. Com [fromBalance], paga com o saldo da conta
  /// Incentiva (se houver saldo). Devolve false se não puder.
  bool payBill(String billId, {bool fromBalance = false}) {
    final bill = allBills.where((b) => b.id == billId).firstOrNull;
    if (bill == null || bill.paid) return false;
    if (fromBalance) {
      if (bill.amountCents > balanceCents) return false;
      balanceCents -= bill.amountCents;
      transactions.insert(
        0,
        Transaction(
          title: 'Pagamento: ${bill.title}',
          subtitle: 'Pago com o saldo Incentiva',
          amountCents: -bill.amountCents,
          date: DateTime.now(),
          kind: TxKind.pixOut,
          reason: SpendReason.contas,
        ),
      );
    }
    bill.paid = true;
    if (linkedBanks.any((b) => !b.demo && b.bills.contains(bill))) backend.markBillPaid(bill.id);
    notifyListeners();
    return true;
  }

  /// Saldo de fim de dia da conta Incentiva nos últimos [days] dias
  /// (reconstruído a partir do extrato, do dia mais antigo ao de hoje).
  List<int> incentivaDailyBalances(int days) {
    final today = DateTime(now.year, now.month, now.day);
    final out = List<int>.filled(days + 1, 0);
    var bal = balanceCents;
    var i = days;
    out[i] = bal;
    final sorted = [...transactions]..sort((a, b) => b.date.compareTo(a.date));
    var t = 0;
    for (var d = 0; d < days; d++) {
      final dayStart = today.subtract(Duration(days: d));
      while (t < sorted.length && !sorted[t].date.isBefore(dayStart)) {
        bal -= sorted[t].amountCents;
        t++;
      }
      i--;
      out[i] = bal < 0 ? 0 : bal;
    }
    return out;
  }

  InvestProduct productById(String id) => products.firstWhere((p) => p.id == id);

  int get investedTotalCents => investments.fold(0, (sum, i) => sum + i.totalCents);
  int get investedYieldCents => investments.fold(0, (sum, i) => sum + i.yieldCents);

  /// Patrimônio: saldo + travado nas missões + liberado + investido.
  int get netWorthCents => balanceCents + lockedTotalCents + releasedAvailableCents + investedTotalCents;

  /// Aplica [cents] do saldo num produto. Devolve false se não puder.
  bool invest(String productId, int cents, {String? goal}) {
    final product = productById(productId);
    if (cents < product.minCents || cents > balanceCents) return false;
    balanceCents -= cents;
    final existing = investments.where((i) => i.product.id == productId).toList();
    final pos = existing.isEmpty ? (Investment(product: product, goal: goal)..principalCents = 0) : existing.first;
    if (existing.isEmpty) investments.add(pos);
    pos.principalCents += cents;
    if (goal != null && goal.trim().isNotEmpty) pos.goal = goal.trim();
    // O primeiro aporte do mês mantém (ou começa) a sequência de meses investindo.
    if (investedThisMonthCents == 0) investStreakMonths += 1;
    investedThisMonthCents += cents;
    transactions.insert(
      0,
      Transaction(
        title: 'Investimento: ${product.name}',
        subtitle: 'Do saldo para o investimento',
        amountCents: -cents,
        date: DateTime.now(),
        kind: TxKind.invest,
      ),
    );
    notifyListeners();
    return true;
  }

  /// Resgata [cents] de um produto para o saldo (rendimento sai primeiro).
  bool redeem(String productId, int cents) {
    final list = investments.where((i) => i.product.id == productId).toList();
    if (list.isEmpty || cents <= 0) return false;
    final pos = list.first;
    if (cents > pos.totalCents) return false;
    final fromYield = cents <= pos.yieldCents ? cents : pos.yieldCents;
    pos.yieldCents -= fromYield;
    pos.principalCents -= cents - fromYield;
    if (pos.totalCents == 0) investments.remove(pos);
    balanceCents += cents;
    transactions.insert(
      0,
      Transaction(
        title: 'Resgate: ${pos.product.name}',
        subtitle: 'Do investimento para o saldo',
        amountCents: cents,
        date: DateTime.now(),
        kind: TxKind.redeem,
      ),
    );
    notifyListeners();
    return true;
  }

  /// Gastos por motivo nos últimos [days] dias (só saídas com motivo).
  Map<SpendReason, int> spendByReason({int days = 30}) {
    final since = now.subtract(Duration(days: days));
    final out = <SpendReason, int>{};
    for (final t in transactions) {
      if (t.reason == null || t.amountCents >= 0 || t.date.isBefore(since)) continue;
      out[t.reason!] = (out[t.reason!] ?? 0) - t.amountCents;
    }
    return out;
  }

  /// Total de saídas (Pix e cartão) por mês, do mais antigo ao atual.
  List<(DateTime, int)> monthlyOut({int months = 6}) {
    final out = <(DateTime, int)>[];
    for (var i = months - 1; i >= 0; i--) {
      final start = DateTime(now.year, now.month - i, 1);
      final end = DateTime(now.year, now.month - i + 1, 1);
      var sum = 0;
      for (final t in transactions) {
        final isOut = t.kind == TxKind.pixOut || t.kind == TxKind.card;
        if (isOut && !t.date.isBefore(start) && t.date.isBefore(end)) sum -= t.amountCents;
      }
      out.add((start, sum));
    }
    return out;
  }

  /// Quanto saiu com hábitos que a pessoa quer largar, nos últimos [days] dias.
  int habitSpendCents({int days = 30}) {
    final m = spendByReason(days: days);
    return [SpendReason.cigarro, SpendReason.apostas, SpendReason.bebida, SpendReason.delivery, SpendReason.impulso]
        .fold(0, (sum, r) => sum + (m[r] ?? 0));
  }

  /// Valida um Pix antes de enviar. Devolve a mensagem de erro, ou null se puder.
  String? pixError(int cents, {DateTime? at}) {
    final when = at ?? DateTime.now();
    if (cents <= 0) return 'Digite um valor.';
    if (cents > balanceCents) return 'Valor maior que o saldo (${formatBRL(balanceCents)}).';
    if (cents > maxPixCents) return 'Acima do limite por Pix (${formatBRL(maxPixCents)}).';
    final night = when.hour >= 20 || when.hour < 6;
    if (night && cents > nightPixLimitCents) {
      return 'Entre 20h e 6h o limite por Pix é ${formatBRL(nightPixLimitCents)}.';
    }
    return null;
  }

  void toggleHideValues() {
    hideValues = !hideValues;
    notifyListeners();
  }

  void toggleConnection(VerificationSource s) {
    connections[s] = !(connections[s] ?? false);
    notifyListeners();
  }

  void setHealthConsent(bool v) {
    healthConsent = v;
    notifyListeners();
  }

  /// Registra uma etapa cumprida e devolve quanto ela liberou.
  int completeStage(String missionId, {required String detail}) {
    final m = byId(missionId);
    if (m.closed) return 0;
    final value = m.nextReleaseCents;
    if (value <= 0) return 0;
    m.releasedCents += value;
    m.streak += 1;
    m.history.insert(0, StageLog(date: DateTime.now(), releasedCents: value, detail: detail));
    transactions.insert(
      0,
      Transaction(
        title: 'Etapa concluída: ${m.title}',
        subtitle: 'Liberado na missão',
        amountCents: value,
        date: DateTime.now(),
        kind: TxKind.missionRelease,
      ),
    );
    notifyListeners();
    return value;
  }

  /// Leva o liberado da missão para o saldo. Zera a sequência.
  int withdraw(String missionId) {
    final m = byId(missionId);
    if (m.closed) return 0;
    final value = m.availableToWithdrawCents;
    if (value <= 0) return 0;
    m.withdrawnCents += value;
    m.streak = 0;
    balanceCents += value;
    transactions.insert(
      0,
      Transaction(
        title: 'Resgate: ${m.title}',
        subtitle: 'Da missão para o saldo',
        amountCents: value,
        date: DateTime.now(),
        kind: TxKind.missionWithdraw,
      ),
    );
    notifyListeners();
    return value;
  }

  /// Encerra a missão e devolve tudo (travado + liberado não resgatado), sem multa.
  int closeMission(String missionId) {
    final m = byId(missionId);
    if (m.closed) return 0; // encerrar duas vezes nunca devolve duas vezes
    final value = m.stillLockedCents + m.availableToWithdrawCents;
    m.withdrawnCents = m.releasedCents;
    m.closed = true;
    balanceCents += value;
    transactions.insert(
      0,
      Transaction(
        title: 'Missão encerrada: ${m.title}',
        subtitle: 'Valor devolvido ao saldo',
        amountCents: value,
        date: DateTime.now(),
        kind: TxKind.missionRefund,
      ),
    );
    notifyListeners();
    return value;
  }

  Mission createMission({
    required MissionTemplate template,
    required int lockedCents,
    required int baseCents,
    required int stepCents,
    required int capCents,
    int? habitDailyCostCents,
  }) {
    if (lockedCents < minLockCents || lockedCents > balanceCents) {
      throw ArgumentError.value(lockedCents, 'lockedCents', 'valor fora do permitido');
    }
    final m = Mission(
      id: 'm${_nextId++}',
      category: template.category,
      title: template.title,
      goal: template.goal,
      unit: template.unit,
      source: template.source,
      curve: ReleaseCurve(
        lockedCents: lockedCents,
        baseCents: baseCents,
        stepCents: stepCents,
        capCents: capCents,
      ),
      startedAt: DateTime.now(),
      habit: template.habit,
      habitDailyCostCents: habitDailyCostCents ?? defaultHabitCost(template.habit),
    );
    balanceCents -= lockedCents;
    missions.insert(0, m);
    transactions.insert(
      0,
      Transaction(
        title: 'Nova missão: ${template.title}',
        subtitle: 'Valor travado',
        amountCents: -lockedCents,
        date: DateTime.now(),
        kind: TxKind.missionLock,
      ),
    );
    notifyListeners();
    return m;
  }

  bool sendPix(PixContact to, int cents, {SpendReason? reason, DateTime? at}) {
    if (pixError(cents, at: at) != null || to.key.trim().isEmpty) return false;
    balanceCents -= cents;
    transactions.insert(
      0,
      Transaction(
        title: 'Pix enviado',
        subtitle: reason == null ? to.name : '${to.name} · ${reason.label}',
        amountCents: -cents,
        date: DateTime.now(),
        kind: TxKind.pixOut,
        reason: reason,
      ),
    );
    notifyListeners();
    return true;
  }

  String money(int cents) => hideValues ? 'R\$ ••••' : formatBRL(cents);

  /// Conta recém-aberta: só o primeiro depósito.
  void _seedNewAccount() {
    balanceCents = 50000;
    investStreakMonths = 0;
    investedThisMonthCents = 0;
    healthConsent = false;
    connections.updateAll((_, __) => false);
    transactions.add(Transaction(
      title: 'Pix recebido',
      subtitle: 'Primeiro depósito na conta',
      amountCents: 50000,
      date: now,
      kind: TxKind.pixIn,
    ));
  }

  void _seedDemo() {
    DateTime daysAgo(int d, [int h = 7]) =>
        DateTime(now.year, now.month, now.day, h, 12).subtract(Duration(days: d));

    // Corrida: 6 etapas; resgatou depois da 3ª, por isso a sequência voltou à base.
    final run = Mission(
      id: 'm1',
      category: MissionCategory.corpo,
      title: 'Correr 5 km',
      goal: '5 km em uma corrida',
      unit: 'corrida',
      source: VerificationSource.appleSaude,
      curve: const ReleaseCurve(lockedCents: 50000, baseCents: 500, stepCents: 200, capCents: 2500),
      startedAt: daysAgo(16),
      releasedCents: 4200,
      withdrawnCents: 2100,
      streak: 3,
      history: [
        StageLog(date: daysAgo(1), releasedCents: 900, detail: '5,2 km em 31 min'),
        StageLog(date: daysAgo(3), releasedCents: 700, detail: '5,0 km em 33 min'),
        StageLog(date: daysAgo(5), releasedCents: 500, detail: '5,1 km em 34 min'),
        StageLog(date: daysAgo(8), releasedCents: 900, detail: '5,0 km em 32 min'),
        StageLog(date: daysAgo(11), releasedCents: 700, detail: '5,3 km em 35 min'),
        StageLog(date: daysAgo(14), releasedCents: 500, detail: '5,0 km em 36 min'),
      ],
    );

    final meditate = Mission(
      id: 'm2',
      category: MissionCategory.mente,
      title: 'Meditar 10 minutos',
      goal: '10 min de mindfulness',
      unit: 'sessão',
      source: VerificationSource.appleSaude,
      curve: const ReleaseCurve(lockedCents: 20000, baseCents: 300, stepCents: 100, capCents: 1000),
      startedAt: daysAgo(5),
      releasedCents: 1800,
      streak: 4,
      history: [
        StageLog(date: daysAgo(0, 6), releasedCents: 600, detail: '12 min · Respiração'),
        StageLog(date: daysAgo(1, 6), releasedCents: 500, detail: '10 min · Atenção plena'),
        StageLog(date: daysAgo(2, 6), releasedCents: 400, detail: '11 min · Respiração'),
        StageLog(date: daysAgo(3, 6), releasedCents: 300, detail: '10 min · Body scan'),
      ],
    );

    final delivery = Mission(
      id: 'm3',
      category: MissionCategory.bolso,
      title: '7 dias sem delivery',
      goal: 'Nenhuma compra em apps de delivery',
      unit: 'semana',
      source: VerificationSource.incentiva,
      curve: const ReleaseCurve(lockedCents: 15000, baseCents: 1000, stepCents: 500, capCents: 3000),
      startedAt: daysAgo(9),
      releasedCents: 1000,
      streak: 1,
      history: [
        StageLog(date: daysAgo(2, 20), releasedCents: 1000, detail: 'Semana 1 sem delivery'),
      ],
    );

    final sleep = Mission(
      id: 'm4',
      category: MissionCategory.mente,
      title: 'Dormir 7 horas',
      goal: '7 h de sono registradas',
      unit: 'noite',
      source: VerificationSource.appleSaude,
      curve: const ReleaseCurve(lockedCents: 5000, baseCents: 500, stepCents: 500, capCents: 1500),
      startedAt: daysAgo(40),
      releasedCents: 5000,
      withdrawnCents: 5000,
      streak: 0,
      history: [
        StageLog(date: daysAgo(30), releasedCents: 500, detail: 'Etapa final'),
      ],
      closed: true,
    );

    final smoke = Mission(
      id: 'm5',
      category: MissionCategory.habito,
      title: 'Um dia sem cigarro',
      goal: 'Passar o dia sem fumar',
      unit: 'dia',
      source: VerificationSource.checkin,
      curve: const ReleaseCurve(lockedCents: 30000, baseCents: 300, stepCents: 100, capCents: 1500),
      startedAt: daysAgo(6),
      releasedCents: 3300,
      streak: 6,
      habit: HabitKind.cigarro,
      habitDailyCostCents: 1200,
      history: [
        for (var d = 0; d < 6; d++)
          StageLog(date: daysAgo(d, 22), releasedCents: 800 - d * 100, detail: 'Dia sem fumar confirmado'),
      ],
    );

    missions.addAll([run, smoke, meditate, delivery, sleep]);

    investments.addAll([
      Investment(product: productById('reserva'), principalCents: 180000, yieldCents: 6412, goal: 'Reserva de emergência'),
      Investment(product: productById('cofrinho'), principalCents: 45000, yieldCents: 1180, goal: 'Viagem para o Nordeste'),
      Investment(product: productById('ipca'), principalCents: 60000, yieldCents: 3925, goal: 'Meu futuro'),
    ]);

    // Gastos com motivo nos últimos meses, para os gráficos.
    const spend = <(int, SpendReason, int, String)>[
      (3, SpendReason.mercado, 18740, 'Mercado Bom Preço'),
      (4, SpendReason.cigarro, 1400, 'Tabacaria Central'),
      (6, SpendReason.delivery, 4290, 'Lanchonete do Zé'),
      (8, SpendReason.contas, 21500, 'Conta de luz'),
      (9, SpendReason.transporte, 6000, 'Recarga do cartão'),
      (11, SpendReason.cigarro, 1400, 'Tabacaria Central'),
      (13, SpendReason.lazer, 5000, 'Cinema'),
      (15, SpendReason.apostas, 5000, 'Site de apostas'),
      (17, SpendReason.mercado, 23410, 'Mercado Bom Preço'),
      (19, SpendReason.delivery, 3890, 'Pizzaria Forno'),
      (22, SpendReason.saude, 8990, 'Farmácia'),
      (24, SpendReason.impulso, 12990, 'Loja de eletrônicos'),
      (27, SpendReason.bebida, 4500, 'Bar do Centro'),
      (38, SpendReason.mercado, 26100, 'Mercado Bom Preço'),
      (41, SpendReason.cigarro, 2800, 'Tabacaria Central'),
      (45, SpendReason.contas, 20800, 'Conta de luz'),
      (50, SpendReason.delivery, 8700, 'Lanchonete do Zé'),
      (55, SpendReason.apostas, 10000, 'Site de apostas'),
      (70, SpendReason.mercado, 24900, 'Mercado Bom Preço'),
      (74, SpendReason.cigarro, 4200, 'Tabacaria Central'),
      (80, SpendReason.contas, 22100, 'Conta de luz'),
      (86, SpendReason.delivery, 11200, 'Pizzaria Forno'),
      (101, SpendReason.mercado, 27300, 'Mercado Bom Preço'),
      (110, SpendReason.apostas, 15000, 'Site de apostas'),
      (115, SpendReason.cigarro, 4200, 'Tabacaria Central'),
      (130, SpendReason.mercado, 25800, 'Mercado Bom Preço'),
      (140, SpendReason.delivery, 12600, 'Lanchonete do Zé'),
      (150, SpendReason.contas, 23900, 'Conta de luz'),
    ];
    for (final (d, reason, cents, who) in spend) {
      transactions.add(Transaction(
        title: 'Pix enviado',
        subtitle: '$who · ${reason.label}',
        amountCents: -cents,
        date: daysAgo(d, 12),
        kind: TxKind.pixOut,
        reason: reason,
      ));
    }

    avoided.addAll([
      AvoidedSpend(reason: SpendReason.cigarro, cents: 1400, date: daysAgo(2, 21)),
      AvoidedSpend(reason: SpendReason.delivery, cents: 3800, date: daysAgo(5, 20)),
    ]);

    transactions.addAll([
      Transaction(
        title: 'Etapa concluída: Meditar 10 minutos',
        subtitle: 'Liberado na missão',
        amountCents: 600,
        date: daysAgo(0, 6),
        kind: TxKind.missionRelease,
      ),
      Transaction(
        title: 'Padaria Pão Quente',
        subtitle: 'Cartão de débito',
        amountCents: -1850,
        date: daysAgo(0, 8),
        kind: TxKind.card,
      ),
      Transaction(
        title: 'Pix recebido',
        subtitle: 'Carlos Lima',
        amountCents: 12000,
        date: daysAgo(1, 19),
        kind: TxKind.pixIn,
      ),
      Transaction(
        title: 'Etapa concluída: Correr 5 km',
        subtitle: 'Liberado na missão',
        amountCents: 900,
        date: daysAgo(1),
        kind: TxKind.missionRelease,
      ),
      Transaction(
        title: 'Pix enviado',
        subtitle: 'Academia Ritmo',
        amountCents: -9900,
        date: daysAgo(2, 10),
        kind: TxKind.pixOut,
      ),
      Transaction(
        title: 'Resgate: Correr 5 km',
        subtitle: 'Da missão para o saldo',
        amountCents: 2100,
        date: daysAgo(10),
        kind: TxKind.missionWithdraw,
      ),
      Transaction(
        title: 'Nova missão: Correr 5 km',
        subtitle: 'Valor travado',
        amountCents: -50000,
        date: daysAgo(16),
        kind: TxKind.missionLock,
      ),
    ]);
    transactions.sort((a, b) => b.date.compareTo(a.date));
  }
}

/// Um gasto que a pessoa decidiu não fazer depois da pausa.
class AvoidedSpend {
  const AvoidedSpend({required this.reason, required this.cents, required this.date});

  final SpendReason reason;
  final int cents;
  final DateTime date;
}

/// Disponibiliza o [AppState] para a árvore de widgets.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
