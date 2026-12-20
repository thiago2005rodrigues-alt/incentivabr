import 'package:flutter/material.dart';

import '../domain/release_curve.dart';

enum MissionCategory { corpo, mente, bolso }

extension MissionCategoryInfo on MissionCategory {
  String get label => switch (this) {
        MissionCategory.corpo => 'Corpo',
        MissionCategory.mente => 'Mente',
        MissionCategory.bolso => 'Bolso',
      };

  String get description => switch (this) {
        MissionCategory.corpo => 'Corrida, caminhada, treino, passos',
        MissionCategory.mente => 'Meditação, sono, leitura, pausa de tela',
        MissionCategory.bolso => 'Guardar, pagar em dia, gastar menos',
      };

  IconData get icon => switch (this) {
        MissionCategory.corpo => Icons.directions_run_rounded,
        MissionCategory.mente => Icons.self_improvement_rounded,
        MissionCategory.bolso => Icons.savings_outlined,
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
  });

  final String title;
  final String subtitle;
  final int amountCents;
  final DateTime date;
  final TxKind kind;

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
