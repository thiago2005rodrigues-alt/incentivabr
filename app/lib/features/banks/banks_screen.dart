import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../data/open_finance.dart';
import '../../domain/money.dart';
import '../../domain/reminders.dart';
import '../../theme/phosphor.dart';
import '../../theme/tokens.dart';
import '../../widgets/charts.dart';
import '../../widgets/common.dart';
import '../../widgets/duo_icon.dart';
import '../../widgets/finance_charts.dart';
import '../../widgets/mascot.dart';
import '../open_finance/open_finance_screen.dart';
import 'bank_detail_screen.dart';
import 'bank_widgets.dart';
import 'bills_screen.dart';
import 'cards_section.dart';
import 'owner_connect_screen.dart';

/// Painel de todos os bancos: saldo consolidado, gráfico com uma linha por
/// banco (na cor de cada um), entradas e saídas, contas por prioridade,
/// empréstimos e um painel resumido de cada banco.
class BanksScreen extends StatefulWidget {
  const BanksScreen({super.key});

  @override
  State<BanksScreen> createState() => _BanksScreenState();
}

class _BanksScreenState extends State<BanksScreen> {
  int _days = 30;
  final Set<String> _hidden = {};
  bool _candles = false;
  String? _candleBank;

  void _connect() => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OpenFinanceScreen()));

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text('Seus bancos', style: ts(24, weight: FontWeight.w800, display: true)),
        actions: [
          IconButton(
            tooltip: 'Conectar banco',
            onPressed: _connect,
            icon: const Icon(PhosphorIconsRegular.plusCircle),
          ),
        ],
      ),
      body: state.linkedBanks.isEmpty ? _empty(context) : _dashboard(context, state),
    );
  }

  Widget _empty(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
      children: [
        if (AppScope.of(context).isOwner)
          const Constrained(child: Padding(padding: EdgeInsets.only(bottom: Space.m), child: RealSyncCard())),
        Constrained(
          child: AppCard(
            padding: const EdgeInsets.all(Space.xl),
            child: Column(
              children: [
                const Mascot(mood: MascotMood.cheer, size: 120),
                const SizedBox(height: Space.m),
                Text('Todos os seus bancos num gráfico só',
                    textAlign: TextAlign.center, style: ts(21, weight: FontWeight.w800, display: true)),
                const SizedBox(height: Space.s),
                Text(
                  'Conecte Nubank, Banco do Brasil, Santander e outros pelo Open Finance. Você vê saldos, o que '
                  'entrou, o que saiu, o que está agendado, empréstimos e as contas que vencem primeiro.',
                  textAlign: TextAlign.center,
                  style: ts(15, color: C.ink2, height: 1.45),
                ),
                const SizedBox(height: Space.l),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 6,
                  runSpacing: 6,
                  children: [for (final b in BankInfo.all.take(6)) BankChip(bank: b)],
                ),
                const SizedBox(height: Space.xl),
                FilledButton.icon(
                  onPressed: _connect,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  icon: const Icon(PhosphorIconsRegular.bank),
                  label: const Text('Conectar meu primeiro banco'),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  /// Velas na cor do banco escolhido. Cheia: o saldo subiu no dia; vazada: desceu.
  Widget _candleView(AppState state, List<LineSeries> series, List<DateTime> dates) {
    final dark = C.palette.dark;
    final banks = [BankInfo.incentiva, for (final lb in state.linkedBanks) lb.bank];
    final pick = banks.firstWhere((b) => b.id == _candleBank, orElse: () => banks.length > 1 ? banks[1] : banks.first);
    final List<DayCandle> candles;
    final lb = state.linked(pick.id);
    if (lb != null) {
      candles = lb.candles.sublist(lb.candles.length - _days - 1);
    } else {
      final v = state.incentivaDailyBalances(_days);
      candles = [
        for (var i = 0; i < v.length; i++)
          DayCandle(
            day: dates[i],
            open: i == 0 ? v[0] : v[i - 1],
            high: i == 0 ? v[0] : (v[i] > v[i - 1] ? v[i] : v[i - 1]),
            low: i == 0 ? v[0] : (v[i] < v[i - 1] ? v[i] : v[i - 1]),
            close: v[i],
          ),
      ];
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CandleChart(
          key: ValueKey('${pick.id}-$_days'),
          candles: candles,
          color: pick.colorOn(dark),
          hideValues: state.hideValues,
        ),
        const SizedBox(height: Space.m),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final b in banks)
              ChoiceChip(
                avatar: CircleAvatar(backgroundColor: b.colorOn(dark), radius: 6),
                label: Text(b.label),
                selected: b.id == pick.id,
                showCheckmark: false,
                onSelected: (_) => setState(() => _candleBank = b.id),
              ),
          ],
        ),
        const SizedBox(height: Space.xs),
        Text('Vela cheia: o saldo subiu no dia. Vela vazada: desceu. Toque numa vela para ver o dia.',
            style: ts(12, color: C.ink3)),
      ],
    );
  }

  Widget _dashboard(BuildContext context, AppState state) {
    final today = DateTime(state.now.year, state.now.month, state.now.day);
    final dates = [for (var i = _days; i >= 0; i--) today.subtract(Duration(days: i))];
    final dark = C.palette.dark;
    final series = <LineSeries>[
      LineSeries(
        label: BankInfo.incentiva.label,
        color: BankInfo.incentiva.colorOn(dark),
        values: state.incentivaDailyBalances(_days),
      ),
      for (final lb in state.linkedBanks)
        LineSeries(
          label: lb.bank.label,
          color: lb.bank.colorOn(dark),
          values: [for (final c in lb.candles.sublist(lb.candles.length - _days - 1)) c.close],
        ),
    ];
    final visible = series.where((s) => !_hidden.contains(s.label)).toList();
    final totalNow = series.fold<int>(0, (s, l) => s + l.values.last);
    final totalThen = series.fold<int>(0, (s, l) => s + l.values.first);
    final change = totalNow - totalThen;
    final since = today.subtract(Duration(days: _days));
    final income = state.linkedBanks.fold<int>(0, (s, b) => s + b.sumSince(BankTxKind.income, since));
    final expense = state.linkedBanks.fold<int>(0, (s, b) => s + b.sumSince(BankTxKind.expense, since));
    final scheduled = state.linkedBanks.fold<int>(0, (s, b) => s + b.scheduledCents);
    final alerts = state.alerts;
    final loans = state.linkedBanks.expand((b) => b.loans).toList();
    final demo = state.linkedBanks.any((b) => b.demo);

    return ListView(
      padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
      children: [
        Constrained(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (state.isOwner)
                const Padding(padding: EdgeInsets.only(bottom: Space.m), child: RealSyncCard()),
              if (demo)
                Padding(
                  padding: const EdgeInsets.only(bottom: Space.m),
                  child: DemoBanner(onTap: () {}),
                ),
              // Total consolidado.
              FadeSlideIn(
                child: AppCard(
                  padding: const EdgeInsets.all(Space.xl),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Todo o seu dinheiro', style: ts(14, color: C.ink3)),
                      const SizedBox(height: 2),
                      state.hideValues
                          ? Text('R\$ ••••••', style: ts(32, weight: FontWeight.w800, display: true))
                          : CountUp(
                              cents: state.consolidatedBalanceCents,
                              format: formatBRL,
                              style: ts(32, weight: FontWeight.w800, display: true, tabular: true),
                            ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          Icon(
                            change >= 0 ? PhosphorIconsRegular.trendUp : PhosphorIconsRegular.trendDown,
                            size: 16,
                            color: change >= 0 ? C.mata : C.erro,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              '${change >= 0 ? '+' : '−'}${state.money(change.abs())} em $_days dias · '
                              '${state.linkedBanks.length + 1} contas',
                              style: ts(13.5, weight: FontWeight.w600, color: change >= 0 ? C.mata : C.erro),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.l),
                      SegmentedButton<int>(
                        segments: const [
                          ButtonSegment(value: 7, label: Text('7 dias')),
                          ButtonSegment(value: 30, label: Text('30 dias')),
                          ButtonSegment(value: 90, label: Text('90 dias')),
                        ],
                        selected: {_days},
                        showSelectedIcon: false,
                        onSelectionChanged: (v) => setState(() => _days = v.first),
                      ),
                      const SizedBox(height: Space.s),
                      Row(
                        children: [
                          Expanded(
                            child: Text(_candles ? 'Velas do saldo diário' : 'Saldo de cada banco',
                                style: ts(15, weight: FontWeight.w700)),
                          ),
                          SegmentedButton<bool>(
                            segments: const [
                              ButtonSegment(value: false, icon: Icon(PhosphorIconsRegular.chartLine), tooltip: 'Linhas'),
                              ButtonSegment(value: true, icon: Icon(PhosphorIconsRegular.chartBar), tooltip: 'Velas'),
                            ],
                            selected: {_candles},
                            showSelectedIcon: false,
                            style: const ButtonStyle(visualDensity: VisualDensity.compact),
                            onSelectionChanged: (v) => setState(() => _candles = v.first),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.m),
                      if (_candles)
                        _candleView(state, series, dates)
                      else if (visible.isEmpty)
                        SizedBox(
                          height: 230,
                          child: Center(child: Text('Toque num banco abaixo para mostrar.', style: ts(14, color: C.ink3))),
                        )
                      else
                        MultiLineChart(
                          key: ValueKey('$_days-${visible.length}'),
                          series: visible,
                          dates: dates,
                          hideValues: state.hideValues,
                        ),
                      if (!_candles) ...[
                      const SizedBox(height: Space.m),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          for (final s in series)
                            FilterChip(
                              avatar: CircleAvatar(backgroundColor: s.color, radius: 6),
                              label: Text(s.label),
                              selected: !_hidden.contains(s.label),
                              showCheckmark: false,
                              onSelected: (on) => setState(() => on ? _hidden.remove(s.label) : _hidden.add(s.label)),
                            ),
                        ],
                      ),
                      const SizedBox(height: Space.xs),
                      Text('Arraste o dedo no gráfico para ver o saldo de cada banco no dia.',
                          style: ts(12, color: C.ink3)),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: Space.m),
              FadeSlideIn(
                delay: const Duration(milliseconds: 80),
                child: Row(
                  children: [
                    Expanded(child: FlowTile(label: 'Entrou', cents: income, kind: BankTxKind.income)),
                    const SizedBox(width: Space.s),
                    Expanded(child: FlowTile(label: 'Saiu', cents: expense, kind: BankTxKind.expense)),
                    const SizedBox(width: Space.s),
                    Expanded(child: FlowTile(label: 'Agendado', cents: scheduled, kind: BankTxKind.scheduled)),
                  ],
                ),
              ),
              if (state.allCards.isNotEmpty) ...[
                SectionHeader(
                  'Seus cartões',
                  action: 'Escolher',
                  onAction: () => showChooseCardsSheet(context),
                ),
                if (state.shownCards.isEmpty)
                  AppCard(
                    child: Text('Nenhum cartão escolhido. Toque em Escolher para mostrar.', style: ts(14, color: C.ink2)),
                  )
                else
                  CardsSection(cards: state.shownCards),
              ],
              SectionHeader(
                'Contas por prioridade',
                action: alerts.isEmpty ? null : 'Ver todas',
                onAction: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const BillsScreen())),
              ),
              if (alerts.isEmpty)
                AppCard(
                  child: Row(
                    children: [
                      IconBubble(PhosphorIconsDuotone.checkCircle, color: C.mata, background: C.mataSoft, size: 40, iconSize: 22),
                      const SizedBox(width: Space.m),
                      Expanded(child: Text('Nenhuma conta para os próximos dias. Tudo em dia!', style: ts(15))),
                    ],
                  ),
                )
              else
                AppCard(
                  padding: const EdgeInsets.symmetric(horizontal: Space.l, vertical: Space.xs),
                  child: Column(
                    children: [
                      for (final (i, b) in alerts.take(4).indexed) ...[
                        if (i > 0) Divider(height: 1, color: C.line.withValues(alpha: 0.6)),
                        BillTile(bill: b, today: state.now),
                      ],
                    ],
                  ),
                ),
              if (loans.isNotEmpty) ...[
                const SectionHeader('Empréstimos'),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: _Stat(label: 'Você ainda deve', value: state.money(state.loanDebtCents), color: C.ink),
                          ),
                          Expanded(
                            child: _Stat(
                              label: 'Parcelas por mês',
                              value: state.money(state.monthlyLoanInstallmentsCents),
                              color: C.bolso,
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: Space.m),
                      for (final l in loans) LoanRow(loan: l),
                    ],
                  ),
                ),
              ],
              const SectionHeader('Por banco'),
              for (final (i, lb) in state.linkedBanks.indexed)
                FadeSlideIn(
                  delay: Duration(milliseconds: 60 * i),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: Space.m),
                    child: _BankCard(linked: lb, days: _days),
                  ),
                ),
              OutlinedButton.icon(
                onPressed: _connect,
                style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(52)),
                icon: const Icon(PhosphorIconsRegular.plus),
                label: const Text('Conectar outro banco'),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value, required this.color});

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: ts(13, color: C.ink3)),
        Text(value, style: ts(18, weight: FontWeight.w800, tabular: true, color: color)),
      ],
    );
  }
}

/// Resumo de um banco: saldo, linha do período, entrou/saiu e contas próximas.
class _BankCard extends StatelessWidget {
  const _BankCard({required this.linked, required this.days});

  final LinkedBank linked;
  final int days;

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final color = linked.bank.colorOn(C.palette.dark);
    final today = DateTime(state.now.year, state.now.month, state.now.day);
    final since = today.subtract(Duration(days: days));
    final values = [for (final c in linked.candles.sublist(linked.candles.length - days - 1)) c.close];
    final change = values.last - values.first;
    final nextBill = Reminders.prioritized(linked.bills, state.now).firstOrNull;
    return AppCard(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => BankDetailScreen(bankId: linked.bank.id)),
      ),
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(height: 4, color: color),
          Padding(
            padding: const EdgeInsets.fromLTRB(Space.l, Space.l, Space.l, Space.m),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    BankAvatar(bank: linked.bank),
                    const SizedBox(width: Space.m),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(linked.bank.name, style: ts(16, weight: FontWeight.w700)),
                          Text(
                            '${change >= 0 ? '+' : '−'}${state.money(change.abs())} em $days dias',
                            style: ts(13, weight: FontWeight.w600, color: change >= 0 ? C.mata : C.erro),
                          ),
                        ],
                      ),
                    ),
                    Text(state.money(linked.balanceCents), style: ts(17, weight: FontWeight.w800, tabular: true)),
                  ],
                ),
                const SizedBox(height: Space.m),
                AreaLineChart(values: values, height: 70, color: color),
                const SizedBox(height: Space.m),
                Row(
                  children: [
                    Expanded(
                      child: Text('Entrou ${state.money(linked.sumSince(BankTxKind.income, since))}',
                          style: ts(13, color: C.ink2, tabular: true)),
                    ),
                    Expanded(
                      child: Text('Saiu ${state.money(linked.sumSince(BankTxKind.expense, since))}',
                          textAlign: TextAlign.right, style: ts(13, color: C.ink2, tabular: true)),
                    ),
                  ],
                ),
                if (nextBill != null) ...[
                  const SizedBox(height: Space.s),
                  UrgencyPill(bill: nextBill, today: state.now, showTitle: true),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Sincronização real (Open Finance pelo Meu Pluggy). Só aparece para a conta
/// do dono, a única liberada por enquanto.
class RealSyncCard extends StatelessWidget {
  const RealSyncCard({super.key});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final at = state.lastSyncAt;
    final status = state.syncing
        ? 'Buscando nos seus bancos...'
        : at != null
            ? 'Atualizado às ${at.hour.toString().padLeft(2, '0')}:${at.minute.toString().padLeft(2, '0')}'
            : state.hasRealBanks
                ? 'Dados da última sincronização'
                : 'Ainda não sincronizado';
    return AppCard(
      color: C.mataSoft,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(PhosphorIconsDuotone.plugsConnected, color: C.mata, size: 26),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Seus bancos de verdade', style: ts(15.5, weight: FontWeight.w800)),
                    Text(status, style: ts(13, color: C.ink2)),
                  ],
                ),
              ),
              const SizedBox(width: Space.s),
              FilledButton.icon(
                onPressed: state.syncing
                    ? null
                    : () async {
                        final messenger = ScaffoldMessenger.of(context);
                        final r = await state.syncRealBanks();
                        messenger.showSnackBar(SnackBar(content: Text(r.message)));
                      },
                icon: state.syncing
                    ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                    : const Icon(PhosphorIconsRegular.arrowsClockwise, size: 18),
                label: const Text('Sincronizar'),
              ),
            ],
          ),
          if (state.lastSyncMessage != null && !state.syncing) ...[
            const SizedBox(height: Space.s),
            Text(state.lastSyncMessage!, style: ts(12.5, color: C.ink3)),
          ],
          const SizedBox(height: Space.xs),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton.icon(
              onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const OwnerConnectScreen())),
              icon: const Icon(PhosphorIconsRegular.sliders, size: 18),
              label: Text(state.connStatus?.configured == true
                  ? 'Conexão: ${state.connStatus!.connections} ${state.connStatus!.connections == 1 ? 'banco' : 'bancos'} · gerenciar'
                  : 'Configurar a conexão com os bancos'),
            ),
          ),
        ],
      ),
    );
  }
}
