import 'dart:async';
import 'dart:math' as math;

import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import '../domain/run_math.dart';

/// Localização real do aparelho (navegador, iPhone ou Android).
///
/// No celular, o app precisa das permissões de localização no
/// `Info.plist` (iOS) e no `AndroidManifest.xml` (Android). Veja o README.
class LocationService {
  LocationService._();

  /// Usado quando a pessoa não libera a localização: Parque Ibirapuera, São Paulo.
  static const fallback = LatLng(-23.5874, -46.6576);

  /// Pede a posição atual. Devolve (posição, true) se for a real, ou
  /// ([fallback], false) se a pessoa negar ou o aparelho não tiver GPS.
  static Future<(LatLng, bool)> current() async {
    try {
      if (!await Geolocator.isLocationServiceEnabled()) return (fallback, false);
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) permission = await Geolocator.requestPermission();
      if (permission == LocationPermission.denied || permission == LocationPermission.deniedForever) {
        return (fallback, false);
      }
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.high, timeLimit: Duration(seconds: 12)),
      );
      return (LatLng(pos.latitude, pos.longitude), true);
    } catch (_) {
      return (fallback, false);
    }
  }

  /// Posições contínuas durante a atividade.
  static Stream<Position> track() => Geolocator.getPositionStream(
        locationSettings: const LocationSettings(accuracy: LocationAccuracy.best, distanceFilter: 3),
      );
}

/// Converte entre metros (x para leste, y para norte) e latitude/longitude,
/// a partir de uma origem. Para distâncias de uma corrida o erro é desprezível.
class LocalProjection {
  const LocalProjection(this.origin);

  final LatLng origin;
  static const _mPerDeg = 111320.0;

  double get _cosLat => math.cos(origin.latitude * math.pi / 180);

  LatLng toLatLng(double x, double y) =>
      LatLng(origin.latitude + y / _mPerDeg, origin.longitude + x / (_mPerDeg * _cosLat));

  (double, double) toXY(LatLng p) =>
      ((p.longitude - origin.longitude) * _mPerDeg * _cosLat, (p.latitude - origin.latitude) * _mPerDeg);
}

/// Atividade rastreada pelo GPS de verdade.
class GpsTrack extends ActivityTrack {
  GpsTrack(this.origin) : projection = LocalProjection(origin);

  final LatLng origin;
  final LocalProjection projection;
  double? _lastAlt;
  int _gain = 0;
  LatLng? _last;

  /// O GPS do celular não mede batimentos.
  @override
  int? get bpm => null;

  @override
  int get elevationGain => _gain;

  /// Recebe uma leitura do GPS. Leituras imprecisas (mais de 30 m) são ignoradas.
  void addFix(Position p) {
    if (p.accuracy > 30) return;
    final here = LatLng(p.latitude, p.longitude);
    final step = _last == null
        ? 0.0
        : Geolocator.distanceBetween(_last!.latitude, _last!.longitude, here.latitude, here.longitude);
    // Saltos impossíveis a pé (mais de 15 m/s) são ruído do GPS.
    if (_last != null && step > 15 * math.max(1, seconds - (points.isEmpty ? 0 : points.last.seconds))) return;
    if (_lastAlt != null && p.altitude - _lastAlt! > 0.8) _gain += (p.altitude - _lastAlt!).round();
    _lastAlt = p.altitude;
    _last = here;
    final (x, y) = projection.toXY(here);
    addPoint(x: x, y: y, step: step, bpm: 0);
  }
}
