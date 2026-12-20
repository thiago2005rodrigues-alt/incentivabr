import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../domain/release_curve.dart';

enum MissionCategory { corpo, mente, bolso, habito }

extension MissionCategoryInfo on MissionCategory {
  String get label => switch (this) {
        MissionCategory.corpo => 'Corpo',
        MissionCategory.mente => 'Mente',
        MissionCategory.bolso => 'Bolso',
        MissionCategory.habito => 'Hábitos',
      };

  String get description => switch (this) {
        MissionCategory.corpo => 'Corrida, caminhada, treino, passos',
        MissionCategory.mente => 'Meditação, sono, leitura, pausa de tela',
        MissionCategory.bolso => 'Guardar, pagar em dia, gastar menos',
        MissionCategory.habito => 'Parar de fumar, apostas, bebida, delivery',
      };

  IconData get icon => switch (this) {
        MissionCategory.corpo => PhosphorIconsRegular.personSimpleRun,
        MissionCategory.mente => PhosphorIconsRegular.flowerLotus,
        MissionCategory.bolso => PhosphorIconsRegular.piggyBank,
        MissionCategory.habito => PhosphorIconsRegular.cigaretteSlash,
      };
}

/// Motivo de um gasto, escolhido pela pessoa antes de enviar um Pix.
/// Os motivos em [needsSecondChance] mostram uma pausa antes de enviar.
enum SpendReason {
  mercado,
  contas,
  saude,
  transporte,
  educacao,
  lazer,
  delivery,
  cigarro,
  apostas,
  bebida,
  impulso,
  outro,
}

extension SpendReasonInfo on SpendReason {
  String get label => switch (this) {
        SpendReason.mercado => 'Mercado',
        SpendReason.contas => 'Contas da casa',
        SpendReason.saude => 'Saúde',
        SpendReason.transporte => 'Transporte',
        SpendReason.educacao => 'Estudo',
        SpendReason.lazer => 'Lazer',
        SpendReason.delivery => 'Delivery',
        SpendReason.cigarro => 'Cigarro',
        SpendReason.apostas => 'Apostas',
        SpendReason.bebida => 'Bebida',
        SpendReason.impulso => 'Compra por impulso',
        SpendReason.outro => 'Outro',
      };

  IconData get icon => switch (this) {
        SpendReason.mercado => PhosphorIconsRegular.basket,
        SpendReason.contas => PhosphorIconsRegular.receipt,
        SpendReason.saude => PhosphorIconsRegular.firstAidKit,
        SpendReason.transporte => PhosphorIconsRegular.bus,
        SpendReason.educacao => PhosphorIconsRegular.book,
        SpendReason.lazer => PhosphorIconsRegular.popcorn,
        SpendReason.delivery => PhosphorIconsRegular.moped,
        SpendReason.cigarro => PhosphorIconsRegular.cigarette,
        SpendReason.apostas => PhosphorIconsRegular.diceFive,
        SpendReason.bebida => PhosphorIconsRegular.martini,
        SpendReason.impulso => PhosphorIconsRegular.lightning,
        SpendReason.outro => PhosphorIconsRegular.dotsThree,
      };

  /// Gastos que costumam pesar no bolso ou na saúde: mostram a pausa de segunda chance.
  bool get needsSecondChance => switch (this) {
        SpendReason.delivery ||
        SpendReason.cigarro ||
        SpendReason.apostas ||
        SpendReason.bebida ||
        SpendReason.impulso =>
          true,
        _ => false,
      };

  /// Frase curta e sem julgamento para a pausa.
  String get pauseLine => switch (this) {
        SpendReason.cigarro => 'Parar de fumar é difícil, e cada dia sem fumar conta.',
        SpendReason.apostas => 'Apostas costumam custar mais do que parecem.',
        SpendReason.bebida => 'Hoje é mesmo o dia para esse gasto?',
        SpendReason.delivery => 'Dá para resolver com o que você já tem em casa?',
        SpendReason.impulso => 'Se ainda quiser amanhã, o dinheiro continua aqui.',
        _ => '',
      };

  /// Missão sugerida na pausa (título do modelo em AppState.templates).
  String? get suggestedMission => switch (this) {
        SpendReason.cigarro => 'Um dia sem cigarro',
        SpendReason.apostas => 'Semana sem apostas',
        SpendReason.bebida => 'Sem álcool por 7 dias',
        SpendReason.delivery => '7 dias sem delivery',
        _ => null,
      };
}

enum VerificationSource { appleSaude, healthConnect, strava, incentiva, checkin }

extension VerificationSourceInfo on VerificationSource {
  String get label => switch (this) {
        VerificationSource.appleSaude => 'Apple Saúde',
        VerificationSource.healthConnect => 'Health Connect',
        VerificationSource.strava => 'Strava',
        VerificationSource.incentiva => 'Sua conta Incentiva',
        VerificationSource.checkin => 'Check-in diário',
      };

  IconData get icon => switch (this) {
        VerificationSource.appleSaude => PhosphorIconsRegular.heart,
        VerificationSource.healthConnect => PhosphorIconsRegular.heartbeat,
        VerificationSource.strava => PhosphorIconsRegular.path,
        VerificationSource.incentiva => PhosphorIconsRegular.bank,
        VerificationSource.checkin => PhosphorIconsRegular.notePencil,
      };
}

class MissionTemplate {
  const MissionTemplate({
    required this.category,
    required this.title,
    required this.goal,
    required this.unit,
    required this.source,
    this.habit,
  });

  final HabitKind? habit;
  final MissionCategory category;
  final String title;
  final String goal;
  final String unit;
  final VerificationSource source;
}

class StageLog {
  const StageLog({required this.date, required this.releasedCents, required this.detail});

  final DateTime date;
  final int releasedCents;
  final String detail;
}

class Mission {
  Mission({
    required this.id,
    required this.category,
    required this.title,
    required this.goal,
    required this.unit,
    required this.source,
    required this.curve,
    required this.startedAt,
    this.releasedCents = 0,
    this.withdrawnCents = 0,
    this.streak = 0,
    List<StageLog>? history,
    this.closed = false,
    this.habit,
    this.habitDailyCostCents = 0,
  }) : history = history ?? [];

  /// Hábito acompanhado (só em missões da categoria Hábitos).
  final HabitKind? habit;

  /// Quanto a pessoa gastava por dia com o hábito (para mostrar a economia).
  final int habitDailyCostCents;

  /// Corrida e caminhada abrem a tela de atividade ao registrar a etapa.
  bool get trackable => unit == 'corrida' || title.startsWith('Caminhar');

  final String id;
  final MissionCategory category;
  final String title;
  final String goal;
  final String unit;
  final VerificationSource source;
  final ReleaseCurve curve;
  final DateTime startedAt;

  /// Total já liberado pelas etapas (inclui o que já foi resgatado).
  int releasedCents;

  /// Parte do liberado que a pessoa já resgatou para o saldo.
  int withdrawnCents;

  /// Etapas seguidas sem resgate.
  int streak;
  final List<StageLog> history;
  bool closed;

  int get lockedCents => curve.lockedCents;
  int get stillLockedCents => lockedCents - releasedCents;
  int get availableToWithdrawCents => releasedCents - withdrawnCents;
  int get stagesDone => history.length;
  double get progress => releasedCents / lockedCents;
  bool get finished => releasedCents >= lockedCents;

  int get nextReleaseCents => curve.nextRelease(releasedCents: releasedCents, streak: streak);

  /// Quanto a próxima etapa liberaria se a pessoa resgatasse agora.
  int get nextReleaseIfWithdrawCents => curve.nextRelease(releasedCents: releasedCents, streak: 0);

  int get stagesLeft => curve.stagesToFinish(releasedCents: releasedCents, streak: streak);
}

enum TxKind { pixIn, pixOut, card, missionLock, missionRelease, missionWithdraw, missionRefund, invest, redeem }

class Transaction {
  const Transaction({
    required this.title,
    required this.subtitle,
    required this.amountCents,
    required this.date,
    required this.kind,
    this.reason,
  });

  final String title;
  final String subtitle;
  final int amountCents;
  final DateTime date;
  final TxKind kind;

  /// Motivo declarado pela pessoa (só em Pix enviado).
  final SpendReason? reason;

  IconData get icon => switch (kind) {
        TxKind.pixIn => PhosphorIconsRegular.arrowDownLeft,
        TxKind.pixOut => PhosphorIconsRegular.arrowUpRight,
        TxKind.card => PhosphorIconsRegular.creditCard,
        TxKind.missionLock => PhosphorIconsRegular.lockSimple,
        TxKind.missionRelease => PhosphorIconsRegular.plant,
        TxKind.missionWithdraw => PhosphorIconsRegular.plant,
        TxKind.missionRefund => PhosphorIconsRegular.lockSimpleOpen,
        TxKind.invest => PhosphorIconsRegular.trendUp,
        TxKind.redeem => PhosphorIconsRegular.arrowDownLeft,
      };
}

class PixContact {
  const PixContact({required this.name, required this.key, required this.bank});

  final String name;
  final String key;
  final String bank;

  String get initials {
    final parts = name.split(' ');
    if (parts.length == 1) return parts.first.substring(0, 1);
    return '${parts.first[0]}${parts.last[0]}';
  }
}

/// Tipo de produto de investimento. Na fase 2 vem do parceiro regulado.
enum InvestKind { reserva, tesouroSelic, cdb, tesouroIpca, cofrinho }

extension InvestKindInfo on InvestKind {
  IconData get icon => switch (this) {
        InvestKind.reserva => PhosphorIconsRegular.shield,
        InvestKind.tesouroSelic => PhosphorIconsRegular.bank,
        InvestKind.cdb => PhosphorIconsRegular.piggyBank,
        InvestKind.tesouroIpca => PhosphorIconsRegular.trendUp,
        InvestKind.cofrinho => PhosphorIconsRegular.flag,
      };
}

/// Produto de investimento exibido na vitrine. Taxas são de exemplo.
class InvestProduct {
  const InvestProduct({
    required this.id,
    required this.kind,
    required this.name,
    required this.description,
    required this.liquidity,
    required this.risk,
    required this.exampleYearlyRate,
    required this.minCents,
    required this.goodFor,
  });

  final String id;
  final InvestKind kind;
  final String name;
  final String description;

  /// Quando dá para resgatar (ex.: "Todo dia", "No vencimento").
  final String liquidity;

  /// 1 = baixo, 2 = médio, 3 = alto.
  final int risk;

  /// Taxa anual de EXEMPLO para simulação (ex.: 0,10 = 10% a.a.).
  final double exampleYearlyRate;
  final int minCents;
  final String goodFor;

  String get riskLabel => switch (risk) {
        1 => 'Risco baixo',
        2 => 'Risco médio',
        _ => 'Risco alto',
      };
}

/// Posição da pessoa num produto.
class Investment {
  Investment({required this.product, this.principalCents = 0, this.yieldCents = 0, this.goal});

  final InvestProduct product;
  int principalCents;
  int yieldCents;

  /// Objetivo opcional (ex.: "Viagem", "Reserva de emergência").
  String? goal;

  int get totalCents => principalCents + yieldCents;
}

/// Hábito que a missão acompanha. Define textos, economia e o botão de SOS.
enum HabitKind { cigarro, apostas, bebida, delivery }

extension HabitKindInfo on HabitKind {
  String get label => switch (this) {
        HabitKind.cigarro => 'cigarro',
        HabitKind.apostas => 'apostas',
        HabitKind.bebida => 'bebida',
        HabitKind.delivery => 'delivery',
      };

  String get cleanLabel => switch (this) {
        HabitKind.cigarro => 'dias sem fumar',
        HabitKind.apostas => 'dias sem apostar',
        HabitKind.bebida => 'dias sem beber',
        HabitKind.delivery => 'dias sem delivery',
      };

  IconData get icon => switch (this) {
        HabitKind.cigarro => PhosphorIconsRegular.cigaretteSlash,
        HabitKind.apostas => PhosphorIconsRegular.prohibit,
        HabitKind.bebida => PhosphorIconsRegular.wine,
        HabitKind.delivery => PhosphorIconsRegular.hamburger,
      };

  /// Onde buscar ajuda gratuita no Brasil.
  String get helpLine => switch (this) {
        HabitKind.cigarro =>
          'O SUS oferece tratamento gratuito para parar de fumar. Informações no Disque Saúde 136.',
        HabitKind.apostas =>
          'Grupos como os Jogadores Anônimos fazem reuniões gratuitas. Se a angústia apertar, o CVV atende no 188, 24 horas.',
        HabitKind.bebida =>
          'Os Alcoólicos Anônimos fazem reuniões gratuitas. Os CAPS AD do SUS também atendem sem custo.',
        HabitKind.delivery => 'Planejar as refeições da semana ajuda muito. Uma lista de mercado já é meio caminho.',
      };
}
