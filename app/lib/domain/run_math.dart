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

/// Simulador determinístico de uma corrida. Usado no mockup e nos testes.
///
/// INTEGRAÇÃO: na fase 2 os pontos vêm do GPS do celular (pacote `geolocator`)
/// ou do relógio, via HealthKit (iPhone/Apple Watch) e Health Connect (Android),
/// pelo pacote `health`. A tela não muda: ela só consome [TrackPoint]s.
class RunSimulator {
  RunSimulator({this.seed = 3, this.basePace = 358});

  final int seed;

  /// Ritmo médio de referência, em segundos por km (358 s = 5'58").
  final int basePace;

  final List<TrackPoint> points = [];
  final List<RunSplit> splits = [];
  double _heading = 0.35;
  double _x = 0;
  double _y = 0;
  double _meters = 0;
  int _seconds = 0;
  int _lastSplitSecond = 0;
  late final math.Random _rnd = math.Random(seed);

  int get seconds => _seconds;
  double get meters => _meters;
  int get bpm => points.isEmpty ? 92 : points.last.bpm;

  /// Ritmo médio até agora (s/km).
  double get avgPace => _meters < 10 ? double.nan : _seconds / (_meters / 1000);

  /// Ritmo dos últimos ~30 s (s/km).
  double get currentPace {
    if (points.length < 2) return double.nan;
    final from = points[math.max(0, points.length - 31)];
    final dm = _meters - from.meters;
    final ds = _seconds - from.seconds;
    if (dm < 5) return double.nan;
    return ds / (dm / 1000);
  }

  /// Avança [dt] segundos de corrida.
  void advance(int dt) {
    for (var i = 0; i < dt; i++) {
      _seconds++;
      // Ritmo varia devagar em torno da base (subidas, cansaço, sprint final).
      final wave = math.sin(_seconds / 140) * 18 + math.sin(_seconds / 37) * 6;
      final pace = basePace + wave + (_rnd.nextDouble() - 0.5) * 10;
      final speed = 1000 / pace; // m/s
      _meters += speed;
      // Rua: mantém direção e às vezes dobra uma esquina.
      if (_rnd.nextDouble() < 0.012) _heading += (_rnd.nextBool() ? 1 : -1) * (math.pi / 2) * (0.6 + _rnd.nextDouble() * 0.4);
      _heading += (_rnd.nextDouble() - 0.5) * 0.04;
      _x += math.cos(_heading) * speed;
      _y += math.sin(_heading) * speed;
      final effort = math.min(1.0, _seconds / 600);
      final hr = (118 + 42 * effort + wave * 0.6 + (_rnd.nextDouble() - 0.5) * 4).round();
      points.add(TrackPoint(x: _x, y: _y, seconds: _seconds, meters: _meters, bpm: hr));
      final km = (_meters / 1000).floor();
      if (km > splits.length) {
        splits.add(RunSplit(km: km, seconds: _seconds - _lastSplitSecond));
        _lastSplitSecond = _seconds;
      }
    }
  }

  /// Elevação simulada ganha (m), proporcional às "subidas".
  int get elevationGain => (_meters / 1000 * 11).round();

  /// Calorias estimadas (aprox. 1 kcal por kg por km, com 70 kg de exemplo).
  int get calories => (_meters / 1000 * 70).round();
}
