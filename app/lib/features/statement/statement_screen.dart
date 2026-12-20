import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';

enum _Filter { tudo, entradas, saidas, missoes }

class StatementScreen extends StatefulWidget {
  const StatementScreen({super.key});

  @override
  State<StatementScreen> createState() => _StatementScreenState();
}

class _StatementScreenState extends State<StatementScreen> {
  _Filter _filter = _Filter.tudo;

  static const _labels = {
    _Filter.tudo: 'Tudo',
    _Filter.entradas: 'Entradas',
    _Filter.saidas: 'Saídas',
    _Filter.missoes: 'Missões',
  };

  bool _match(Transaction t) {
    final mission = t.kind == TxKind.missionLock ||
        t.kind == TxKind.missionRelease ||
        t.kind == TxKind.missionWithdraw ||
        t.kind == TxKind.missionRefund;
    return switch (_filter) {
      _Filter.tudo => true,
      _Filter.entradas => t.amountCents > 0 && !mission,
      _Filter.saidas => t.amountCents < 0 && !mission,
      _Filter.missoes => mission,
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final list = state.transactions.where(_match).toList();
    return Scaffold(
      appBar: AppBar(title: const Text('Extrato')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, 0, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      for (final f in _Filter.values)
                        Padding(
                          padding: const EdgeInsets.only(right: Space.s),
                          child: ChoiceChip(
                            label: Text(_labels[f]!, style: ts(14, weight: FontWeight.w600)),
                            selected: _filter == f,
                            selectedColor: C.mataSoft,
                            showCheckmark: false,
                            side: BorderSide(color: _filter == f ? C.mata : C.line),
                            onSelected: (_) => setState(() => _filter = f),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: Space.l),
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
                  child: list.isEmpty
                      ? Padding(
                          padding: const EdgeInsets.all(Space.xl),
                          child: Text('Nada por aqui ainda.', style: ts(15, color: C.ink3)),
                        )
                      : Column(children: [for (final t in list) TxTile(t)]),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
