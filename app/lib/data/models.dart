import 'package:flutter/material.dart';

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
        MissionCategory.corpo => Icons.directions_run_rounded,
        MissionCategory.mente => Icons.self_improvement_rounded,
        MissionCategory.bolso => Icons.savings_outlined,
        MissionCategory.habito => Icons.smoke_free_rounded,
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
        SpendReason.mercado => Icons.shopping_basket_outlined,
        SpendReason.contas => Icons.receipt_long_outlined,
        SpendReason.saude => Icons.medical_services_outlined,
        SpendReason.transporte => Icons.directions_bus_outlined,
        SpendReason.educacao => Icons.menu_book_outlined,
        SpendReason.lazer => Icons.movie_outlined,
        SpendReason.delivery => Icons.delivery_dining_outlined,
        SpendReason.cigarro => Icons.smoking_rooms_outlined,
        SpendReason.apostas => Icons.casino_outlined,
        SpendReason.bebida => Icons.local_bar_outlined,
        SpendReason.impulso => Icons.bolt_outlined,
        SpendReason.outro => Icons.more_horiz_rounded,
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
        VerificationSource.appleSaude => Icons.favorite_outline_rounded,
        VerificationSource.healthConnect => Icons.monitor_heart_outlined,
        VerificationSource.strava => Icons.route_outlined,
        VerificationSource.incentiva => Icons.account_balance_outlined,
        VerificationSource.checkin => Icons.edit_note_rounded,
      };
}

class MissionTemplate {
  const MissionTemplate({
    required this.category,
    required this.title,
    required this.goal,
    required this.unit,
    required this.source,
  });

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
  }) : history = history ?? [];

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

enum TxKind { pixIn, pixOut, card, missionLock, missionRelease, missionWithdraw, missionRefund }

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
        TxKind.pixIn => Icons.south_west_rounded,
        TxKind.pixOut => Icons.north_east_rounded,
        TxKind.card => Icons.credit_card_rounded,
        TxKind.missionLock => Icons.lock_outline_rounded,
        TxKind.missionRelease => Icons.eco_outlined,
        TxKind.missionWithdraw => Icons.eco_outlined,
        TxKind.missionRefund => Icons.lock_open_rounded,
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
