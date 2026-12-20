import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/money.dart';
import '../../domain/run_math.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../missions/stage_check_screen.dart';

/// De onde vêm os dados da atividade.
///
/// INTEGRAÇÃO (fase 2):
/// - [watch]: Apple Watch via HealthKit (pacote `health`, permissão de treino e rota).
/// - [phone]: GPS do próprio celular (pacote `geolocator`, permissão de localização).
/// - [wearOs]: relógios Android via Health Connect (pacote `health`).
/// Hoje os três usam o [RunSimulator], que produz os mesmos [TrackPoint]s.
enum RunSource { watch, phone, wearOs }

extension RunSourceInfo on RunSource {
  String get label => switch (this) {
        RunSource.watch => 'Apple Watch',
        RunSource.phone => 'GPS do celular',
        RunSource.wearOs => 'Relógio Android',
      };

  String get detail => switch (this) {
        RunSource.watch => 'Pelo app Saúde do iPhone',
        RunSource.phone => 'Leve o celular com você',
        RunSource.wearOs => 'Pelo Health Connect',
      };

  IconData get icon => switch (this) {
        RunSource.watch => Icons.watch_outlined,
        RunSource.phone => Icons.smartphone_rounded,
        RunSource.wearOs => Icons.watch_rounded,
      };

  VerificationSource get verification => switch (this) {
        RunSource.watch => VerificationSource.appleSaude,
        RunSource.phone => VerificationSource.appleSaude,
        RunSource.wearOs => VerificationSource.healthConnect,
      };
}

enum _Phase { setup, countdown, live, summary }

/// Corrida ou caminhada ao vivo: mapa, tempo, ritmo, batimentos, parciais e
/// mensagens de apoio. Ao terminar, registra a etapa da missão.
class RunScreen extends StatefulWidget {
  const RunScreen({super.key, this.missionId, this.walk = false});

  final String? missionId;
  final bool walk;

  @override
  State<RunScreen> createState() => _RunScreenState();
}

class _RunScreenState extends State<RunScreen> with SingleTickerProviderStateMixin {
  _Phase _phase = _Phase.setup;
  RunSource _source = RunSource.watch;
  double _goalKm = 5;
  int _speed = 12;
  bool _paused = false;
  bool _registered = false;
  int _countdown = 3;
  RunSimulator _sim = RunSimulator();
  late final Ticker _ticker = createTicker(_onTick);
  Duration _lastTick = Duration.zero;
  double _carry = 0;
  String? _cheer;
  int _cheeredKm = 0;
  int _cheerSerial = 0;

  static const _kmCheers = [
    'Primeiro km! O começo é a parte mais difícil, e ele já passou.',
    '2 km. Solta os ombros e respira fundo.',
    'Passou da metade! Seu corpo está agradecendo.',
    'Só mais um pouco. Você já provou que consegue.',
    'Meta batida! Que orgulho de você.',
  ];

  bool _goalSet = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_goalSet) return;
    _goalSet = true;
    final m = _mission;
    if (m != null) {
      final km = RegExp(r'(\d+)\s*km').firstMatch(m.title);
      if (km != null) _goalKm = double.parse(km.group(1)!);
      if (widget.walk) _goalKm = 6; // ~8 mil passos
    }
  }

  Mission? get _mission {
    final id = widget.missionId;
    if (id == null) return null;
    return AppScope.of(context).missions.where((m) => m.id == id).firstOrNull;
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------ fluxo

  Future<void> _start() async {
    setState(() {
      _phase = _Phase.countdown;
      _countdown = 3;
      _sim = RunSimulator(seed: DateTime.now().millisecond, basePace: widget.walk ? 640 : 358);
    });
    for (var i = 3; i >= 0; i--) {
      if (!mounted || _phase != _Phase.countdown) return;
      setState(() => _countdown = i);
      HapticFeedback.selectionClick();
      await Future<void>.delayed(const Duration(milliseconds: 850));
    }
    if (!mounted || _phase != _Phase.countdown) return;
    setState(() {
      _phase = _Phase.live;
      _cheer = 'Bora! Comece leve, o ritmo vem.';
      _cheerSerial++;
    });
    _lastTick = Duration.zero;
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (_paused || _phase != _Phase.live) return;
    _carry += dt * _speed;
    final whole = _carry.floor();
    if (whole <= 0) return;
    _carry -= whole;
    _sim.advance(whole);
    final km = (_sim.meters / 1000).floor();
    if (km > _cheeredKm) {
      _cheeredKm = km;
      HapticFeedback.mediumImpact();
      _cheer = km >= _goalKm
          ? _kmCheers.last
          : km - 1 < _kmCheers.length - 1
              ? _kmCheers[km - 1]
              : '$km km! Cada passo conta.';
      _cheerSerial++;
    }
    setState(() {});
  }

  void _togglePause() {
    setState(() {
      _paused = !_paused;
      _cheer = _paused ? 'Pausado. Beba uma água, sem pressa.' : 'De volta! Bom ritmo.';
      _cheerSerial++;
    });
  }

  Future<void> _finish() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Terminar a ${widget.walk ? 'caminhada' : 'corrida'}?',
            style: ts(20, weight: FontWeight.w800, display: true)),
        content: Text(
          _sim.meters / 1000 >= _goalKm
              ? 'Você bateu a meta de ${_goalKmLabel()}. Bora registrar!'
              : 'Faltam ${formatDistance(_goalKm * 1000 - _sim.meters)} para a meta. Você pode continuar ou terminar assim mesmo.',
          style: ts(15, color: C.ink2, height: 1.45),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Continuar')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Terminar')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    _ticker.stop();
    HapticFeedback.heavyImpact();
    setState(() => _phase = _Phase.summary);
  }

  String _goalKmLabel() => '${_goalKm.toStringAsFixed(_goalKm % 1 == 0 ? 0 : 1).replaceAll('.', ',')} km';

  void _register() {
    final m = _mission;
    if (m == null || _registered) return;
    final state = AppScope.of(context);
    final detail = '${formatDistance(_sim.meters)} em ${formatDuration(_sim.seconds)}';
    final value = state.completeStage(m.id, detail: detail);
    setState(() => _registered = true);
    final messenger = ScaffoldMessenger.of(context);
    Navigator.of(context).pop();
    messenger.showSnackBar(SnackBar(
      content: Text(value > 0
          ? 'Etapa registrada! ${formatBRL(value)} liberados. A próxima libera ${formatBRL(m.nextReleaseCents)}.'
          : 'Atividade salva.'),
    ));
  }

  // ------------------------------------------------------------------ telas

  @override
  Widget build(BuildContext context) {
    final title = widget.walk ? 'Caminhada' : 'Corrida';
    return PopScope(
      canPop: _phase == _Phase.setup || _phase == _Phase.summary,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop && _phase == _Phase.live) _finish();
      },
      child: Scaffold(
        appBar: _phase == _Phase.countdown
            ? null
            : AppBar(
                title: Text(_phase == _Phase.summary ? 'Resumo da ${title.toLowerCase()}' : title),
              ),
        body: AnimatedSwitcher(
          duration: MediaQuery.of(context).disableAnimations ? Duration.zero : const Duration(milliseconds: 350),
          child: switch (_phase) {
            _Phase.setup => _setup(context),
            _Phase.countdown => _countdownView(),
            _Phase.live => _live(context),
            _Phase.summary => _summary(context),
          },
        ),
      ),
    );
  }

  Widget _setup(BuildContext context) {
    final state = AppScope.of(context);
    final m = _mission;
    return ListView(
      key: const ValueKey('setup'),
      padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
      children: [
        Constrained(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FadeSlideIn(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.card),
                  child: SizedBox(
                    height: 190,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        CustomPaint(painter: RouteMapPainter(points: const [], palette: C.palette, showPulse: true)),
                        Positioned(
                          left: 12,
                          top: 12,
                          child: _Pill(icon: Icons.gps_fixed_rounded, text: 'Sinal de GPS bom', color: C.mata),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              if (m != null) ...[
                const SizedBox(height: Space.m),
                FadeSlideIn(
                  delay: const Duration(milliseconds: 80),
                  child: AppCard(
                    color: C.ipeSoft,
                    child: Row(
                      children: [
                        Icon(Icons.eco_rounded, color: C.bolso),
                        const SizedBox(width: Space.m),
                        Expanded(
                          child: Text(
                            'Missão "${m.title}": completar ${_goalKmLabel()} libera ${state.money(m.nextReleaseCents)}.',
                            style: ts(15, weight: FontWeight.w600),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
              const SectionHeader('Registrar com'),
              for (final (i, s) in RunSource.values.indexed)
                FadeSlideIn(
                  delay: Duration(milliseconds: 120 + i * 60),
                  child: Padding(
                    padding: const EdgeInsets.only(bottom: Space.s),
                    child: _SourceTile(
                      source: s,
                      selected: _source == s,
                      connected: s == RunSource.phone || (state.connections[s.verification] ?? false),
                      onTap: () => setState(() => _source = s),
                      onConnect: () => state.toggleConnection(s.verification),
                    ),
                  ),
                ),
              const SectionHeader('Meta de hoje'),
              Wrap(
                spacing: Space.s,
                runSpacing: Space.s,
                children: [
                  for (final km in widget.walk ? const [3.0, 6.0, 8.0] : const [3.0, 5.0, 10.0, 21.0])
                    ChoiceChip(
                      label: Text('${km.toStringAsFixed(0)} km'),
                      selected: _goalKm == km,
                      showCheckmark: false,
                      onSelected: (_) => setState(() => _goalKm = km),
                    ),
                ],
              ),
              const SizedBox(height: Space.l),
              Row(
                children: [
                  Icon(Icons.fast_forward_rounded, size: 18, color: C.ink3),
                  const SizedBox(width: 6),
                  Expanded(child: Text('Demonstração acelerada', style: ts(14, color: C.ink2))),
                  SegmentedButton<int>(
                    segments: const [
                      ButtonSegment(value: 1, label: Text('1×')),
                      ButtonSegment(value: 12, label: Text('12×')),
                      ButtonSegment(value: 40, label: Text('40×')),
                    ],
                    selected: {_speed},
                    showSelectedIcon: false,
                    onSelectionChanged: (v) => setState(() => _speed = v.first),
                  ),
                ],
              ),
              const SizedBox(height: Space.xl),
              Center(child: _BigStartButton(onPressed: _start)),
              const SizedBox(height: Space.l),
              if (m != null)
                Center(
                  child: TextButton.icon(
                    onPressed: () => Navigator.of(context).pushReplacement(
                      MaterialPageRoute<void>(builder: (_) => StageCheckScreen(missionId: m.id)),
                    ),
                    icon: const Icon(Icons.download_rounded),
                    label: const Text('Já correu? Importar do app Saúde'),
                  ),
                ),
              const SizedBox(height: Space.s),
              Text(
                'Mockup: a atividade é simulada. Na versão real, o GPS e os batimentos vêm do relógio ou do celular, '
                'e a rota fica só no seu aparelho.',
                textAlign: TextAlign.center,
                style: ts(12.5, color: C.ink3, height: 1.4),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _countdownView() {
    return ColoredBox(
      key: const ValueKey('countdown'),
      color: C.mata,
      child: Center(
        child: TweenAnimationBuilder<double>(
          key: ValueKey(_countdown),
          tween: Tween(begin: 1.8, end: 1),
          duration: const Duration(milliseconds: 500),
          curve: Curves.easeOutBack,
          builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
          child: Text(
            _countdown == 0 ? 'Vai!' : '$_countdown',
            style: ts(120, weight: FontWeight.w800, display: true, color: C.onPrimary),
          ),
        ),
      ),
    );
  }

  Widget _live(BuildContext context) {
    final progress = (_sim.meters / (_goalKm * 1000)).clamp(0.0, 1.0);
    return Column(
      key: const ValueKey('live'),
      children: [
        Expanded(
          flex: 5,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(painter: RouteMapPainter(points: _sim.points, palette: C.palette, showPulse: !_paused)),
              Positioned(
                left: 12,
                top: 12,
                child: _Pill(icon: _source.icon, text: _source.label, color: C.cofre),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: _Pill(icon: Icons.favorite_rounded, text: '${_sim.bpm} bpm', color: C.erro),
              ),
              Positioned(
                left: 12,
                right: 12,
                bottom: 12,
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 400),
                  transitionBuilder: (child, a) => SlideTransition(
                    position: Tween(begin: const Offset(0, 0.4), end: Offset.zero).animate(a),
                    child: FadeTransition(opacity: a, child: child),
                  ),
                  child: _cheer == null
                      ? const SizedBox.shrink()
                      : Container(
                          key: ValueKey(_cheerSerial),
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          decoration: BoxDecoration(
                            color: C.surface.withValues(alpha: 0.95),
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: const [BoxShadow(blurRadius: 12, color: Color(0x33000000))],
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.campaign_rounded, color: C.mata),
                              const SizedBox(width: Space.s),
                              Expanded(child: Text(_cheer!, style: ts(14.5, weight: FontWeight.w600))),
                            ],
                          ),
                        ),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          flex: 5,
          child: Container(
            color: C.surface,
            padding: const EdgeInsets.fromLTRB(Space.xl, Space.l, Space.xl, Space.l),
            child: Constrained(
              maxWidth: 520,
              child: Column(
                children: [
                  Text(
                    (_sim.meters / 1000).toStringAsFixed(2).replaceAll('.', ','),
                    style: ts(64, weight: FontWeight.w800, display: true, tabular: true, height: 1),
                  ),
                  Text('quilômetros', style: ts(14, color: C.ink3)),
                  const SizedBox(height: Space.m),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(value: progress, minHeight: 8, color: C.mata, backgroundColor: C.line),
                  ),
                  const SizedBox(height: 4),
                  Text('${(progress * 100).round()}% da meta de ${_goalKmLabel()}', style: ts(12.5, color: C.ink3)),
                  const Spacer(),
                  Row(
                    children: [
                      _Stat(label: 'Tempo', value: formatDuration(_sim.seconds)),
                      _Stat(label: 'Ritmo agora', value: formatPace(_sim.currentPace)),
                      _Stat(label: 'Ritmo médio', value: formatPace(_sim.avgPace)),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _RoundButton(
                        icon: _paused ? Icons.play_arrow_rounded : Icons.pause_rounded,
                        label: _paused ? 'Continuar' : 'Pausar',
                        filled: true,
                        onPressed: _togglePause,
                      ),
                      const SizedBox(width: Space.xl),
                      _RoundButton(icon: Icons.stop_rounded, label: 'Terminar', filled: false, onPressed: _finish),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _summary(BuildContext context) {
    final state = AppScope.of(context);
    final m = _mission;
    final reached = _sim.meters / 1000 >= _goalKm;
    final splits = _sim.splits;
    final avgBpm = _sim.points.isEmpty ? 0 : _sim.points.map((p) => p.bpm).reduce((a, b) => a + b) ~/ _sim.points.length;
    return ListView(
      key: const ValueKey('summary'),
      padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
      children: [
        Constrained(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              FadeSlideIn(
                child: Text(
                  reached ? 'Missão cumprida! 🎉' : 'Cada passo conta.',
                  style: ts(28, weight: FontWeight.w800, display: true),
                ),
              ),
              const SizedBox(height: Space.xs),
              FadeSlideIn(
                delay: const Duration(milliseconds: 80),
                child: Text(
                  reached
                      ? 'Você completou ${formatDistance(_sim.meters)}. Isso é cuidado com você mesmo.'
                      : 'Hoje foram ${formatDistance(_sim.meters)}. Amanhã tem mais, e você já sabe o caminho.',
                  style: ts(15.5, color: C.ink2, height: 1.45),
                ),
              ),
              const SizedBox(height: Space.l),
              FadeSlideIn(
                delay: const Duration(milliseconds: 140),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.card),
                  child: SizedBox(
                    height: 220,
                    child: CustomPaint(painter: RouteMapPainter(points: _sim.points, palette: C.palette, showPulse: false)),
                  ),
                ),
              ),
              const SizedBox(height: Space.m),
              FadeSlideIn(
                delay: const Duration(milliseconds: 200),
                child: AppCard(
                  child: Column(
                    children: [
                      Row(children: [
                        _Stat(label: 'Distância', value: formatDistance(_sim.meters)),
                        _Stat(label: 'Tempo', value: formatDuration(_sim.seconds)),
                        _Stat(label: 'Ritmo médio', value: formatPace(_sim.avgPace)),
                      ]),
                      const SizedBox(height: Space.l),
                      Row(children: [
                        _Stat(label: 'Batimentos', value: '$avgBpm bpm'),
                        _Stat(label: 'Subida', value: '${_sim.elevationGain} m'),
                        _Stat(label: 'Calorias', value: '${_sim.calories} kcal'),
                      ]),
                    ],
                  ),
                ),
              ),
              if (splits.isNotEmpty) ...[
                const SectionHeader('Parciais'),
                AppCard(
                  child: Column(
                    children: [
                      for (final s in splits) _SplitRow(split: s, best: splits.map((e) => e.seconds).reduce(math.min), worst: splits.map((e) => e.seconds).reduce(math.max)),
                    ],
                  ),
                ),
              ],
              const SizedBox(height: Space.xl),
              if (m != null && !m.closed && !m.finished)
                FilledButton.icon(
                  onPressed: _registered ? null : _register,
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  icon: const Icon(Icons.eco_rounded),
                  label: Text(reached
                      ? 'Registrar etapa e liberar ${state.money(m.nextReleaseCents)}'
                      : 'Registrar mesmo assim'),
                )
              else
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(56)),
                  child: const Text('Concluir'),
                ),
              if (m != null && !reached) ...[
                const SizedBox(height: Space.s),
                Text(
                  'Abaixo da meta, a etapa pode não ser aceita. Na versão real, a verificação confere a distância.',
                  textAlign: TextAlign.center,
                  style: ts(12.5, color: C.ink3),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------ peças

class _SourceTile extends StatelessWidget {
  const _SourceTile({
    required this.source,
    required this.selected,
    required this.connected,
    required this.onTap,
    required this.onConnect,
  });

  final RunSource source;
  final bool selected;
  final bool connected;
  final VoidCallback onTap;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? C.mataSoft : C.surface,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(Space.l),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? C.mata : C.line, width: selected ? 2 : 1),
          ),
          child: Row(
            children: [
              Icon(source.icon, color: selected ? C.mata : C.ink2, size: 28),
              const SizedBox(width: Space.m),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(source.label, style: ts(15.5, weight: FontWeight.w700)),
                    Text(source.detail, style: ts(13, color: C.ink3)),
                  ],
                ),
              ),
              if (connected)
                _Pill(icon: Icons.check_circle_rounded, text: 'Conectado', color: C.mata)
              else
                TextButton(onPressed: onConnect, child: const Text('Conectar')),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text, required this.color});

  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: C.surface.withValues(alpha: 0.95), borderRadius: BorderRadius.circular(99)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: color),
          const SizedBox(width: 5),
          Text(text, style: ts(12.5, weight: FontWeight.w700, color: C.ink)),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(value, style: ts(22, weight: FontWeight.w800, display: true, tabular: true)),
          ),
          const SizedBox(height: 2),
          Text(label, style: ts(12.5, color: C.ink3)),
        ],
      ),
    );
  }
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.label, required this.filled, required this.onPressed});

  final IconData icon;
  final String label;
  final bool filled;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Semantics(
          button: true,
          label: label,
          excludeSemantics: true,
          child: Material(
            color: filled ? C.mata : C.surface,
            shape: CircleBorder(side: BorderSide(color: filled ? C.mata : C.line, width: 2)),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onPressed,
              child: SizedBox.square(
                dimension: 68,
                child: Icon(icon, size: 34, color: filled ? C.onPrimary : C.ink),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label, style: ts(13, weight: FontWeight.w600, color: C.ink2)),
      ],
    );
  }
}

/// Botão "Começar" que pulsa devagar.
class _BigStartButton extends StatefulWidget {
  const _BigStartButton({required this.onPressed});

  final VoidCallback onPressed;

  @override
  State<_BigStartButton> createState() => _BigStartButtonState();
}

class _BigStartButtonState extends State<_BigStartButton> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.of(context).disableAnimations && !_c.isAnimating) _c.repeat();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: 150,
      child: Stack(
        alignment: Alignment.center,
        children: [
          AnimatedBuilder(
            animation: _c,
            builder: (context, _) => Container(
              width: 110 + 40 * _c.value,
              height: 110 + 40 * _c.value,
              decoration: BoxDecoration(shape: BoxShape.circle, color: C.mata.withValues(alpha: 0.25 * (1 - _c.value))),
            ),
          ),
          Semantics(
            button: true,
            label: 'Começar',
            excludeSemantics: true,
            child: Material(
              color: C.mata,
              shape: const CircleBorder(),
              elevation: 4,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: widget.onPressed,
                child: SizedBox.square(
                  dimension: 110,
                  child: Center(
                    child: Text('Começar', style: ts(18, weight: FontWeight.w800, color: C.onPrimary)),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SplitRow extends StatelessWidget {
  const _SplitRow({required this.split, required this.best, required this.worst});

  final RunSplit split;
  final int best;
  final int worst;

  @override
  Widget build(BuildContext context) {
    final span = math.max(1, worst - best);
    final factor = 0.55 + 0.45 * (1 - (split.seconds - best) / span);
    final isBest = split.seconds == best;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SizedBox(width: 44, child: Text('km ${split.km}', style: ts(13.5, weight: FontWeight.w600, color: C.ink2))),
          Expanded(
            child: LayoutBuilder(
              builder: (context, box) => Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: box.maxWidth * factor,
                  height: 14,
                  decoration: BoxDecoration(
                    color: isBest ? C.mata : C.mata.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(7),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: Space.s),
          SizedBox(
            width: 56,
            child: Text(formatPace(split.seconds.toDouble()), textAlign: TextAlign.right, style: ts(14, weight: FontWeight.w700, tabular: true)),
          ),
          SizedBox(width: 22, child: isBest ? Icon(Icons.bolt_rounded, size: 18, color: C.bolso) : null),
        ],
      ),
    );
  }
}

/// Mapa estilizado desenhado no app: quarteirões, um parque, um rio e a rota.
///
/// INTEGRAÇÃO: trocar por um mapa real (ex.: `flutter_map` com OpenStreetMap,
/// ou Apple/Google Maps) mantendo a rota por cima.
class RouteMapPainter extends CustomPainter {
  RouteMapPainter({required this.points, required this.palette, required this.showPulse});

  final List<TrackPoint> points;
  final Palette palette;
  final bool showPulse;

  @override
  void paint(Canvas canvas, Size size) {
    final dark = palette.dark;
    final land = dark ? const Color(0xFF17211C) : const Color(0xFFEFF1EA);
    final block = dark ? const Color(0xFF1F2B25) : const Color(0xFFE2E6DC);
    final street = dark ? const Color(0xFF2C3A33) : const Color(0xFFFFFFFF);
    final park = dark ? const Color(0xFF1E3A2C) : const Color(0xFFCFE8D5);
    final water = dark ? const Color(0xFF1B3346) : const Color(0xFFC6DFF0);

    canvas.drawRect(Offset.zero & size, Paint()..color = land);

    // Escala: cabe a rota inteira, com folga; sem rota, 1 px = 2 m.
    var minX = -150.0, maxX = 150.0, minY = -150.0, maxY = 150.0;
    for (final p in points) {
      minX = math.min(minX, p.x);
      maxX = math.max(maxX, p.x);
      minY = math.min(minY, p.y);
      maxY = math.max(maxY, p.y);
    }
    const pad = 36.0;
    final scale = math.min((size.width - pad * 2) / (maxX - minX), (size.height - pad * 2) / (maxY - minY));
    final cx = (minX + maxX) / 2;
    final cy = (minY + maxY) / 2;
    Offset toScreen(double x, double y) =>
        Offset(size.width / 2 + (x - cx) * scale, size.height / 2 - (y - cy) * scale);

    // Rio e parque, fixos no mundo (se movem junto com a rota).
    final river = Path();
    for (var i = -60; i <= 60; i++) {
      final wx = i * 60.0;
      final wy = -420 + math.sin(i / 6) * 90;
      final o = toScreen(wx, wy);
      i == -60 ? river.moveTo(o.dx, o.dy) : river.lineTo(o.dx, o.dy);
    }
    canvas.drawPath(river, Paint()
      ..color = water
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(10, 70 * scale));
    final parkCenter = toScreen(380, 260);
    canvas.drawOval(
      Rect.fromCenter(center: parkCenter, width: 520 * scale, height: 340 * scale),
      Paint()..color = park,
    );

    // Quarteirões em grade de 120 m.
    const blockM = 120.0;
    final streetW = math.max(2.0, 14 * scale);
    final startX = ((cx - size.width / scale) / blockM).floor() * blockM;
    final startY = ((cy - size.height / scale) / blockM).floor() * blockM;
    final blockPaint = Paint()..color = block;
    for (var x = startX; x < cx + size.width / scale; x += blockM) {
      for (var y = startY; y < cy + size.height / scale; y += blockM) {
        final a = toScreen(x, y + blockM);
        final r = Rect.fromLTWH(a.dx + streetW / 2, a.dy + streetW / 2, blockM * scale - streetW, blockM * scale - streetW);
        if (r.width > 1 && r.height > 1) {
          canvas.drawRRect(RRect.fromRectAndRadius(r, Radius.circular(3 * scale.clamp(0.3, 2))), blockPaint);
        }
      }
    }
    // Avenidas.
    final avenue = Paint()
      ..color = street
      ..strokeWidth = math.max(3, 22 * scale);
    canvas.drawLine(toScreen(cx - 5000, 0), toScreen(cx + 5000, 0), avenue);
    canvas.drawLine(toScreen(0, cy - 5000), toScreen(0, cy + 5000), avenue);

    if (points.isEmpty) {
      _pin(canvas, size.center(Offset.zero), palette.mata);
      return;
    }

    // Rota com contorno, colorida do começo (verde) ao fim (amarelo-ipê).
    final pts = <Offset>[toScreen(0, 0), for (final p in points) toScreen(p.x, p.y)];
    final step = math.max(1, pts.length ~/ 400);
    final route = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = step; i < pts.length; i += step) {
      route.lineTo(pts[i].dx, pts[i].dy);
    }
    route.lineTo(pts.last.dx, pts.last.dy);
    canvas.drawPath(route, Paint()
      ..color = Colors.white.withValues(alpha: dark ? 0.25 : 0.9)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 9
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);
    final bounds = route.getBounds();
    canvas.drawPath(route, Paint()
      ..shader = LinearGradient(colors: [palette.mata, palette.ipe]).createShader(bounds.inflate(1))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 5
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round);

    // Marcas de km.
    var nextKm = 1000.0;
    for (final p in points) {
      if (p.meters >= nextKm) {
        final o = toScreen(p.x, p.y);
        canvas.drawCircle(o, 9, Paint()..color = palette.surface);
        canvas.drawCircle(o, 9, Paint()
          ..color = palette.mata
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2);
        final tp = TextPainter(
          text: TextSpan(text: '${(nextKm / 1000).round()}', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, color: palette.ink)),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, o - Offset(tp.width / 2, tp.height / 2));
        nextKm += 1000;
      }
    }

    // Largada e posição atual.
    canvas.drawCircle(pts.first, 7, Paint()..color = palette.surface);
    canvas.drawCircle(pts.first, 5, Paint()..color = palette.mata);
    _pin(canvas, pts.last, palette.cofre);
  }

  void _pin(Canvas canvas, Offset at, Color color) {
    if (showPulse) {
      final t = (DateTime.now().millisecondsSinceEpoch % 1500) / 1500;
      canvas.drawCircle(at, 10 + 18 * t, Paint()..color = color.withValues(alpha: 0.35 * (1 - t)));
    }
    canvas.drawCircle(at, 10, Paint()..color = Colors.white);
    canvas.drawCircle(at, 7, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant RouteMapPainter old) => true;
}
