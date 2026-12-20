import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart' show Position;
import 'package:latlong2/latlong.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/money.dart';
import '../../domain/run_math.dart';
import '../../services/location.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import '../missions/stage_check_screen.dart';
import 'run_map.dart';

/// De onde vêm os dados da atividade.
///
/// INTEGRAÇÃO (fase 2):
/// - [watch]: Apple Watch via HealthKit (pacote `health`, permissão de treino e rota).
/// - [phone]: GPS do próprio celular. JÁ É REAL (pacote `geolocator`), no navegador e no app.
/// - [wearOs]: relógios Android via Health Connect (pacote `health`).
/// Relógios ainda usam o [RunSimulator] (partindo da sua localização real).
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
        RunSource.watch => PhosphorIconsRegular.watch,
        RunSource.phone => PhosphorIconsRegular.deviceMobile,
        RunSource.wearOs => PhosphorIconsRegular.watch,
      };

  VerificationSource get verification => switch (this) {
        RunSource.watch => VerificationSource.appleSaude,
        RunSource.phone => VerificationSource.incentiva,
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
  ActivityTrack _track = RunSimulator();
  LatLng _origin = LocationService.fallback;
  bool _locating = true;
  bool _realLocation = false;
  StreamSubscription<Position>? _gps;

  /// Rastreio por GPS de verdade: celular escolhido e localização liberada.
  bool get _realGps => _source == RunSource.phone && _realLocation;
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
    _locate();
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

  Future<void> _locate() async {
    if (!_locating) setState(() => _locating = true);
    final (pos, real) = await LocationService.current();
    if (!mounted) return;
    setState(() {
      _origin = pos;
      _realLocation = real;
      _locating = false;
      if (real) _source = RunSource.phone;
    });
  }

  @override
  void dispose() {
    _gps?.cancel();
    _ticker.dispose();
    super.dispose();
  }

  // ------------------------------------------------------------------ fluxo

  Future<void> _start() async {
    setState(() {
      _phase = _Phase.countdown;
      _countdown = 3;
      _carry = 0;
      _cheeredKm = 0;
      _track = _realGps
          ? GpsTrack(_origin)
          : RunSimulator(seed: DateTime.now().millisecond, basePace: widget.walk ? 640 : 358);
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
    final track = _track;
    if (track is GpsTrack) {
      _gps = LocationService.track().listen(
        (p) {
          if (!_paused && _phase == _Phase.live) track.addFix(p);
        },
        onError: (_) {
          if (!mounted) return;
          setState(() {
            _cheer = 'O sinal de GPS caiu. Continue, a gente retoma quando voltar.';
            _cheerSerial++;
          });
        },
      );
    }
    _ticker.start();
  }

  void _onTick(Duration elapsed) {
    final dt = (elapsed - _lastTick).inMicroseconds / 1e6;
    _lastTick = elapsed;
    if (_paused || _phase != _Phase.live) return;
    final track = _track;
    _carry += dt * (track is RunSimulator ? _speed : 1);
    final whole = _carry.floor();
    if (whole <= 0) return;
    _carry -= whole;
    if (track is RunSimulator) {
      track.advance(whole);
    } else {
      track.tick(whole); // no GPS real, o tempo passa e os pontos chegam pelo stream
    }
    final km = (_track.meters / 1000).floor();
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
          _track.meters / 1000 >= _goalKm
              ? 'Você bateu a meta de ${_goalKmLabel()}. Bora registrar!'
              : 'Faltam ${formatDistance(_goalKm * 1000 - _track.meters)} para a meta. Você pode continuar ou terminar assim mesmo.',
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
    await _gps?.cancel();
    _gps = null;
    if (!mounted) return;
    HapticFeedback.heavyImpact();
    setState(() => _phase = _Phase.summary);
  }

  String _goalKmLabel() => '${_goalKm.toStringAsFixed(_goalKm % 1 == 0 ? 0 : 1).replaceAll('.', ',')} km';

  void _register() {
    final m = _mission;
    if (m == null || _registered) return;
    final state = AppScope.of(context);
    final detail = '${formatDistance(_track.meters)} em ${formatDuration(_track.seconds)}';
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
                    height: 230,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        RunMap(key: ValueKey(_origin), origin: _origin, points: const []),
                        Positioned(
                          left: 12,
                          top: 12,
                          child: _Pill(
                            icon: _locating
                                ? PhosphorIconsRegular.crosshairSimple
                                : _realLocation
                                    ? PhosphorIconsRegular.crosshair
                                    : PhosphorIconsRegular.mapPin,
                            text: _locating
                                ? 'Buscando sua localização…'
                                : _realLocation
                                    ? 'Você está aqui'
                                    : 'Localização padrão (São Paulo)',
                            color: _realLocation ? C.mata : C.ink3,
                          ),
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
                        Icon(PhosphorIconsRegular.plant, color: C.bolso),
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
                      connected: s == RunSource.phone ? _realLocation : (state.connections[s.verification] ?? false),
                      connectedLabel: s == RunSource.phone ? 'GPS ativo' : 'Conectado',
                      onTap: () => setState(() => _source = s),
                      onConnect: s == RunSource.phone ? _locate : () => state.toggleConnection(s.verification),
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
              if (_realGps)
                SupportNote(
                  'GPS de verdade ligado: o mapa, a distância e o ritmo vêm do seu celular. Bora para a rua!',
                  icon: PhosphorIconsRegular.crosshair,
                )
              else
              Row(
                children: [
                  Icon(PhosphorIconsRegular.fastForward, size: 18, color: C.ink3),
                  const SizedBox(width: 6),
                  Expanded(child: Text('Simulação (relógio em breve)', style: ts(14, color: C.ink2))),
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
                    icon: const Icon(PhosphorIconsRegular.downloadSimple),
                    label: const Text('Já correu? Importar do app Saúde'),
                  ),
                ),
              const SizedBox(height: Space.s),
              Text(
                'Com o GPS do celular a corrida é real. Apple Watch e relógios Android ainda são simulados até a '
                'integração com o Saúde e o Health Connect. A rota fica só no seu aparelho.',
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
    final progress = (_track.meters / (_goalKm * 1000)).clamp(0.0, 1.0);
    return Column(
      key: const ValueKey('live'),
      children: [
        Expanded(
          flex: 5,
          child: Stack(
            fit: StackFit.expand,
            children: [
              RunMap(origin: _origin, points: _track.points, follow: !_paused),
              Positioned(
                left: 12,
                top: 12,
                child: _Pill(icon: _source.icon, text: _realGps ? 'GPS real' : '${_source.label} (simulado)', color: C.cofre),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: _Pill(
                  icon: PhosphorIconsRegular.heart,
                  text: _track.bpm == null ? '-- bpm' : '${_track.bpm} bpm',
                  color: C.erro,
                ),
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
                              Icon(PhosphorIconsRegular.megaphone, color: C.mata),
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
                    (_track.meters / 1000).toStringAsFixed(2).replaceAll('.', ','),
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
                      _Stat(label: 'Tempo', value: formatDuration(_track.seconds)),
                      _Stat(label: 'Ritmo agora', value: formatPace(_track.currentPace)),
                      _Stat(label: 'Ritmo médio', value: formatPace(_track.avgPace)),
                    ],
                  ),
                  const Spacer(),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _RoundButton(
                        icon: _paused ? PhosphorIconsRegular.play : PhosphorIconsRegular.pause,
                        label: _paused ? 'Continuar' : 'Pausar',
                        filled: true,
                        onPressed: _togglePause,
                      ),
                      const SizedBox(width: Space.xl),
                      _RoundButton(icon: PhosphorIconsRegular.stop, label: 'Terminar', filled: false, onPressed: _finish),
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
    final reached = _track.meters / 1000 >= _goalKm;
    final splits = _track.splits;
    final avgBpm = _track.bpm == null || _track.points.isEmpty
        ? null
        : _track.points.map((p) => p.bpm).reduce((a, b) => a + b) ~/ _track.points.length;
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
                      ? 'Você completou ${formatDistance(_track.meters)}. Isso é cuidado com você mesmo.'
                      : 'Hoje foram ${formatDistance(_track.meters)}. Amanhã tem mais, e você já sabe o caminho.',
                  style: ts(15.5, color: C.ink2, height: 1.45),
                ),
              ),
              const SizedBox(height: Space.l),
              FadeSlideIn(
                delay: const Duration(milliseconds: 140),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(Radii.card),
                  child: SizedBox(
                    height: 260,
                    child: RunMap(origin: _origin, points: _track.points, fitRoute: true),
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
                        _Stat(label: 'Distância', value: formatDistance(_track.meters)),
                        _Stat(label: 'Tempo', value: formatDuration(_track.seconds)),
                        _Stat(label: 'Ritmo médio', value: formatPace(_track.avgPace)),
                      ]),
                      const SizedBox(height: Space.l),
                      Row(children: [
                        _Stat(label: 'Batimentos', value: avgBpm == null ? '--' : '$avgBpm bpm'),
                        _Stat(label: 'Subida', value: '${_track.elevationGain} m'),
                        _Stat(label: 'Calorias', value: '${_track.calories} kcal'),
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
                  icon: const Icon(PhosphorIconsRegular.plant),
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
    this.connectedLabel = 'Conectado',
  });

  final RunSource source;
  final bool selected;
  final bool connected;
  final String connectedLabel;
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
                _Pill(icon: PhosphorIconsRegular.checkCircle, text: connectedLabel, color: C.mata)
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
          SizedBox(width: 22, child: isBest ? Icon(PhosphorIconsRegular.lightning, size: 18, color: C.bolso) : null),
        ],
      ),
    );
  }
}
