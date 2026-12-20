import 'package:flutter/widgets.dart';

import '../domain/money.dart';
import '../domain/release_curve.dart';
import '../theme/tokens.dart';
import 'models.dart';

/// Estado do mockup. Tudo em memória, sem rede.
/// Na fase 2 vira um repositório que conversa com a API Incentiva.
class AppState extends ChangeNotifier {
  AppState({DateTime? now}) : now = now ?? DateTime.now() {
    _seed();
  }

  final DateTime now;

  /// Menor valor que dá para travar numa missão (R\$ 20).
  static const minLockCents = 2000;

  final String userName = 'Ana';
  final String userFullName = 'Ana Beatriz Souza';
  final String userCpfMasked = '***.482.716-**';
  final String partnerName = 'Asaas Gestão Financeira';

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
    ),
    MissionTemplate(
      category: MissionCategory.habito,
      title: 'Fumar menos que ontem',
      goal: 'Menos cigarros do que no dia anterior',
      unit: 'dia',
      source: VerificationSource.checkin,
    ),
    MissionTemplate(
      category: MissionCategory.habito,
      title: 'Semana sem gastar com cigarro',
      goal: 'Nenhum Pix com o motivo Cigarro em 7 dias',
      unit: 'semana',
      source: VerificationSource.incentiva,
    ),
    MissionTemplate(
      category: MissionCategory.habito,
      title: 'Semana sem apostas',
      goal: 'Nenhum Pix com o motivo Apostas em 7 dias',
      unit: 'semana',
      source: VerificationSource.incentiva,
    ),
    MissionTemplate(
      category: MissionCategory.habito,
      title: 'Sem álcool por 7 dias',
      goal: 'Passar o dia sem beber',
      unit: 'dia',
      source: VerificationSource.checkin,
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

  bool sendPix(PixContact to, int cents, {SpendReason? reason}) {
    if (cents <= 0 || cents > balanceCents) return false;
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

  void _seed() {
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

    missions.addAll([run, meditate, delivery, sleep]);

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
