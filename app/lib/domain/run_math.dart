import 'dart:math' as math;

/// Um ponto da atividade (corrida ou caminhada).
class TrackPoint {
  const TrackPoint({required this.x, required this.y, required this.seconds, required this.meters, required this.bpm});

  /// Posição no plano do mapa, em metros a partir da largada.
  final double x;
  final double y;
  final int seconds;
  final double meters;
  final int bpm;
}

/// Parcial de 1 km.
class RunSplit {
  const RunSplit({required this.km, required this.seconds});

  final int km;
  final int seconds;
}

/// Formata ritmo em min/km: 5'58".
String formatPace(double secondsPerKm) {
  if (secondsPerKm.isNaN || secondsPerKm.isInfinite || secondsPerKm <= 0) return '--\'--"';
  final s = secondsPerKm.round();
  return '${s ~/ 60}\'${(s % 60).toString().padLeft(2, '0')}"';
}

/// Formata duração: 31:04 ou 1:02:10.
String formatDuration(int seconds) {
  final h = seconds ~/ 3600;
  final m = (seconds % 3600) ~/ 60;
  final s = seconds % 60;
  final mm = m.toString().padLeft(2, '0');
  final ss = s.toString().padLeft(2, '0');
  return h > 0 ? '$h:$mm:$ss' : '$m:$ss';
}

/// Formata distância: 5,21 km ou 820 m.
String formatDistance(double meters) {
  if (meters < 1000) return '${meters.round()} m';
  final km = (meters / 1000).toStringAsFixed(2).replaceAll('.', ',');
  return '$km km';
}

/// Uma atividade em andamento: pontos, parciais e números derivados.
/// [RunSimulator] (demonstração) e o rastreio por GPS real estendem esta classe.
abstract class ActivityTrack {
  final List<TrackPoint> points = [];
  final List<RunSplit> splits = [];
  int _seconds = 0;
  double _meters = 0;
  int _lastSplitSecond = 0;

  int get seconds => _seconds;
  double get meters => _meters;

  /// Batimentos atuais, ou null quando a fonte não mede (ex.: só o GPS do celular).
  int? get bpm;

  /// Ritmo médio até agora (s/km).
  double get avgPace => _meters < 10 ? double.nan : _seconds / (_meters / 1000);

  /// Ritmo dos últimos ~30 s (s/km).
  double get currentPace {
    if (points.length < 2) return double.nan;
    var from = points.first;
    for (var i = points.length - 1; i >= 0; i--) {
      if (_seconds - points[i].seconds >= 30) {
        from = points[i];
        break;
      }
    }
    final dm = _meters - from.meters;
    final ds = _seconds - from.seconds;
    if (dm < 5 || ds <= 0) return double.nan;
    return ds / (dm / 1000);
  }

  /// Elevação ganha (m). O simulador estima; o GPS soma as subidas reais.
  int get elevationGain;

  /// Calorias estimadas (aprox. 1 kcal por kg por km, com 70 kg de exemplo).
  int get calories => (_meters / 1000 * 70).round();

  /// Faz o tempo passar sem novo ponto (ex.: parado no semáforo).
  void tick(int dt) => _seconds += dt;

  /// Acrescenta um ponto andando [step] metros até (x, y).
  void addPoint({required double x, required double y, required double step, required int bpm}) {
    _meters += step;
    points.add(TrackPoint(x: x, y: y, seconds: _seconds, meters: _meters, bpm: bpm));
    final km = (_meters / 1000).floor();
    while (km > splits.length) {
      splits.add(RunSplit(km: splits.length + 1, seconds: _seconds - _lastSplitSecond));
      _lastSplitSecond = _seconds;
    }
  }
}

/// Simulador determinístico de uma corrida. Usado na demonstração e nos testes.
///
/// INTEGRAÇÃO: os batimentos e a rota do relógio vêm do HealthKit (Apple Watch)
/// e do Health Connect (Android) pelo pacote `health`. O GPS do celular já é
/// real (veja `services/gps_tracker.dart`).
class RunSimulator extends ActivityTrack {
  RunSimulator({this.seed = 3, this.basePace = 358});

  final int seed;

  /// Ritmo médio de referência, em segundos por km (358 s = 5'58").
  final int basePace;

  double _heading = 0.35;
  double _x = 0;
  double _y = 0;
  late final math.Random _rnd = math.Random(seed);

  @override
  int get bpm => points.isEmpty ? 92 : points.last.bpm;

  @override
  int get elevationGain => (meters / 1000 * 11).round();

  /// Avança [dt] segundos de corrida.
  void advance(int dt) {
    for (var i = 0; i < dt; i++) {
      tick(1);
      // Ritmo varia devagar em torno da base (subidas, cansaço, sprint final).
      final wave = math.sin(seconds / 140) * 18 + math.sin(seconds / 37) * 6;
      final pace = basePace + wave + (_rnd.nextDouble() - 0.5) * 10;
      final speed = 1000 / pace; // m/s
      // Rua: mantém direção e às vezes dobra uma esquina.
      if (_rnd.nextDouble() < 0.012) _heading += (_rnd.nextBool() ? 1 : -1) * (math.pi / 2) * (0.6 + _rnd.nextDouble() * 0.4);
      _heading += (_rnd.nextDouble() - 0.5) * 0.04;
      _x += math.cos(_heading) * speed;
      _y += math.sin(_heading) * speed;
      final effort = math.min(1.0, seconds / 600);
      final hr = (118 + 42 * effort + wave * 0.6 + (_rnd.nextDouble() - 0.5) * 4).round();
      addPoint(x: _x, y: _y, step: speed, bpm: hr);
    }
  }
}
