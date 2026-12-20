import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../domain/run_math.dart';
import '../../services/location.dart';
import '../../theme/tokens.dart';

/// Mapa real (OpenStreetMap) com a rota da atividade por cima.
///
/// - [follow]: a câmera acompanha a posição atual (durante a corrida).
/// - [fitRoute]: enquadra a rota inteira (no resumo).
///
/// Os tiles públicos do OpenStreetMap servem para testes e uso leve. Antes de
/// lançar, troque [tileUrl] por um provedor com chave (MapTiler, Stadia, etc.)
/// e libere o domínio dele na CSP do `vercel.json`.
class RunMap extends StatefulWidget {
  const RunMap({
    super.key,
    required this.origin,
    required this.points,
    this.follow = false,
    this.fitRoute = false,
    this.interactive = true,
  });

  static const tileUrl = 'https://tile.openstreetmap.org/{z}/{x}/{y}.png';

  final LatLng origin;
  final List<TrackPoint> points;
  final bool follow;
  final bool fitRoute;
  final bool interactive;

  @override
  State<RunMap> createState() => _RunMapState();
}

class _RunMapState extends State<RunMap> {
  final _controller = MapController();
  bool _ready = false;

  LocalProjection get _proj => LocalProjection(widget.origin);

  List<LatLng> get _route => [
        widget.origin,
        for (final p in widget.points) _proj.toLatLng(p.x, p.y),
      ];

  void _syncCamera() {
    if (!_ready) return;
    final route = _route;
    if (widget.fitRoute && route.length > 1) {
      _controller.fitCamera(
        CameraFit.coordinates(coordinates: route, padding: const EdgeInsets.all(40), maxZoom: 17),
      );
    } else if (widget.follow) {
      _controller.move(route.last, _controller.camera.zoom);
    } else if (widget.points.isEmpty) {
      _controller.move(widget.origin, _controller.camera.zoom);
    }
  }

  @override
  void didUpdateWidget(covariant RunMap oldWidget) {
    super.didUpdateWidget(oldWidget);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _syncCamera();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final route = _route;
    final dark = C.palette.dark;
    final kmMarks = <(int, LatLng)>[];
    var nextKm = 1000.0;
    for (final p in widget.points) {
      if (p.meters >= nextKm) {
        kmMarks.add(((nextKm / 1000).round(), _proj.toLatLng(p.x, p.y)));
        nextKm += 1000;
      }
    }

    return Semantics(
      label: 'Mapa da atividade',
      child: FlutterMap(
        mapController: _controller,
        options: MapOptions(
          initialCenter: route.last,
          initialZoom: 16,
          minZoom: 3,
          maxZoom: 19,
          backgroundColor: dark ? const Color(0xFF1A1F1C) : const Color(0xFFE8ECE6),
          interactionOptions: InteractionOptions(
            flags: widget.interactive ? InteractiveFlag.all & ~InteractiveFlag.rotate : InteractiveFlag.none,
          ),
          onMapReady: () {
            _ready = true;
            _syncCamera();
          },
        ),
        children: [
          TileLayer(
            urlTemplate: RunMap.tileUrl,
            userAgentPackageName: 'br.com.incentivabr.app',
            maxZoom: 19,
            tileBuilder: dark ? darkModeTileBuilder : null,
          ),
          if (route.length > 1)
            PolylineLayer(
              polylines: [
                Polyline(
                  points: route,
                  strokeWidth: 6,
                  color: C.mata,
                  borderStrokeWidth: 3,
                  borderColor: dark ? const Color(0xCC000000) : const Color(0xE6FFFFFF),
                ),
              ],
            ),
          MarkerLayer(
            markers: [
              for (final (km, at) in kmMarks)
                Marker(
                  point: at,
                  width: 24,
                  height: 24,
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: C.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: C.mata, width: 2),
                    ),
                    child: Text('$km', style: ts(11, weight: FontWeight.w800)),
                  ),
                ),
              if (route.length > 1)
                Marker(
                  point: route.first,
                  width: 18,
                  height: 18,
                  child: Container(
                    decoration: BoxDecoration(
                      color: C.mata,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 3),
                    ),
                  ),
                ),
              Marker(point: route.last, width: 44, height: 44, child: _YouAreHere(pulse: widget.follow || widget.points.isEmpty)),
            ],
          ),
          const RichAttributionWidget(
            alignment: AttributionAlignment.bottomLeft,
            attributions: [TextSourceAttribution('Colaboradores do OpenStreetMap')],
          ),
        ],
      ),
    );
  }
}

/// Ponto azul "você está aqui", com um pulso suave.
class _YouAreHere extends StatefulWidget {
  const _YouAreHere({required this.pulse});

  final bool pulse;

  @override
  State<_YouAreHere> createState() => _YouAreHereState();
}

class _YouAreHereState extends State<_YouAreHere> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(covariant _YouAreHere oldWidget) {
    super.didUpdateWidget(oldWidget);
    _sync();
  }

  void _sync() {
    final animate = widget.pulse && !MediaQuery.of(context).disableAnimations;
    if (animate && !_c.isAnimating) _c.repeat();
    if (!animate && _c.isAnimating) _c.stop();
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const blue = Color(0xFF2F6FED);
    return AnimatedBuilder(
      animation: _c,
      builder: (context, _) => Stack(
        alignment: Alignment.center,
        children: [
          Container(
            width: 16 + 28 * _c.value,
            height: 16 + 28 * _c.value,
            decoration: BoxDecoration(shape: BoxShape.circle, color: blue.withValues(alpha: 0.35 * (1 - _c.value))),
          ),
          Container(
            width: 18,
            height: 18,
            decoration: BoxDecoration(
              color: blue,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [BoxShadow(blurRadius: 6, color: Color(0x55000000))],
            ),
          ),
        ],
      ),
    );
  }
}
