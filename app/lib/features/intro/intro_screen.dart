import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../services/sfx.dart';
import '../../theme/tokens.dart';
import '../../widgets/brand.dart';
import '../shell.dart';

/// Abertura do app: a logo é desenhada à mão, o som cresce, há um impacto
/// e o nome aparece. Dura cerca de 4,8 segundos e dá para pular com um toque.
///
/// Respeita "reduzir movimento": nesse caso mostra só o quadro final.
class IntroScreen extends StatefulWidget {
  const IntroScreen({super.key, this.playSound = true, this.replay = false});

  /// Os testes desligam o som.
  final bool playSound;

  /// Aberta pelo perfil: ao terminar, só volta.
  final bool replay;

  @override
  State<IntroScreen> createState() => _IntroScreenState();
}

class _IntroScreenState extends State<IntroScreen> with SingleTickerProviderStateMixin {
  static const _seconds = 4.8;
  static const _bgDeep = Color(0xFF040A08);
  static const _bgGlow = Color(0xFF14513C);
  static const _coin = Color(0xFF2FBF8A);
  static const _leaf = Color(0xFFF4B000);
  static const _ink = Color(0xFF04170F);
  static const _name = 'Incentiva BR';

  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4800),
  );
  late final List<_Spark> _sparks = _makeSparks();
  bool _started = false;
  bool _left = false;

  static List<_Spark> _makeSparks() {
    final rnd = math.Random(5);
    return List.generate(30, (i) {
      return _Spark(
        angle: rnd.nextDouble() * math.pi * 2,
        speed: 0.18 + rnd.nextDouble() * 0.42,
        size: 1.6 + rnd.nextDouble() * 2.6,
        gold: rnd.nextBool(),
      );
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final reduce = MediaQuery.of(context).disableAnimations;
    final state = AppScope.of(context);
    if (reduce) {
      _c.value = 0.8;
      Future<void>.delayed(const Duration(milliseconds: 1200), _leave);
      return;
    }
    if (widget.playSound && state.introSound) Sfx.playIntro();
    _c.addStatusListener((s) {
      if (s == AnimationStatus.completed) _leave();
    });
    _c.forward();
  }

  void _leave() {
    if (_left || !mounted) return;
    _left = true;
    Sfx.stop();
    if (widget.replay) {
      Navigator.of(context).pop();
      return;
    }
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 500),
        pageBuilder: (context, animation, secondary) => const AppShell(),
        transitionsBuilder: (context, animation, secondary, child) =>
            FadeTransition(opacity: animation, child: child),
      ),
    );
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgDeep,
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _leave,
        child: Semantics(
          label: 'Abertura do Incentiva BR. Toque para pular.',
          child: AnimatedBuilder(
            animation: _c,
            builder: (context, _) => _frame(context),
          ),
        ),
      ),
    );
  }

  double _w(double sec, double a, double b) => ((sec - a) / (b - a)).clamp(0.0, 1.0).toDouble();

  Widget _frame(BuildContext context) {
    final sec = _c.value * _seconds;
    final draw = Curves.easeInOut.transform(_w(sec, 0.3, 1.95));
    final afterHit = _w(sec, 2.0, 2.6);
    final pop = afterHit == 0 ? 1.0 : 1.0 + 0.09 * math.sin(math.pi * math.min(afterHit * 1.6, 1.0));
    final flash = sec < 2.0 ? 0.0 : 1.0 - _w(sec, 2.0, 2.45);
    final bloom = Curves.easeIn.transform(_w(sec, 0.6, 2.0)) * 0.55 +
        (sec > 2.0 ? 0.35 * (1 - _w(sec, 2.0, 3.6)) : 0.0);
    final fadeOut = _w(sec, 4.3, 4.8);
    final tagline = Curves.easeOut.transform(_w(sec, 2.9, 3.6));
    final hint = _w(sec, 1.0, 1.6) * (1 - _w(sec, 2.0, 2.4));

    final size = MediaQuery.sizeOf(context);
    final logoSize = math.min(size.width * 0.46, 220.0);

    return Stack(
      fit: StackFit.expand,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: const Alignment(0, -0.12),
              radius: 0.35 + 0.65 * bloom,
              colors: [_bgGlow.withValues(alpha: 0.15 + 0.85 * bloom), _bgDeep],
            ),
          ),
        ),
        Positioned.fill(
          child: CustomPaint(
            painter: _SparksPainter(sparks: _sparks, t: _w(sec, 2.0, 4.2), centerY: size.height * 0.44),
          ),
        ),
        Opacity(
          opacity: 1 - fadeOut,
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Transform.scale(
                  scale: pop,
                  child: HandDrawnLogo(
                    progress: draw,
                    size: logoSize,
                    coin: _coin,
                    leaf: _leaf,
                    mark: _ink,
                  ),
                ),
                const SizedBox(height: 28),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: FittedBox(fit: BoxFit.scaleDown, child: _wordmark(sec)),
                ),
                const SizedBox(height: 12),
                Opacity(
                  opacity: tagline,
                  child: Transform.translate(
                    offset: Offset(0, (1 - tagline) * 8),
                    child: Text(
                      'Cada passo libera mais.',
                      style: ts(16, color: Colors.white70, letterSpacing: 0.6),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        Positioned.fill(
          child: IgnorePointer(
            child: ColoredBox(color: const Color(0xFFFFE9A8).withValues(alpha: 0.32 * flash)),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.topRight,
            child: TextButton(
              onPressed: _leave,
              style: TextButton.styleFrom(foregroundColor: Colors.white70),
              child: const Text('Pular'),
            ),
          ),
        ),
        SafeArea(
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.only(bottom: 20),
              child: Opacity(
                opacity: hint * (1 - fadeOut),
                child: Text('Toque para pular', style: ts(13, color: Colors.white54)),
              ),
            ),
          ),
        ),
      ],
    );
  }

  /// O nome aparece letra por letra, logo depois do impacto.
  Widget _wordmark(double sec) {
    final letters = <Widget>[];
    for (var i = 0; i < _name.length; i++) {
      final p = Curves.easeOutCubic.transform(_w(sec, 2.05 + i * 0.045, 2.5 + i * 0.045));
      final isBr = i >= 9; // " BR"
      letters.add(
        Opacity(
          opacity: p,
          child: Transform.translate(
            offset: Offset(0, (1 - p) * 16),
            child: Text(
              _name[i],
              style: ts(
                40,
                weight: isBr ? FontWeight.w500 : FontWeight.w800,
                display: true,
                color: isBr ? Colors.white70 : Colors.white,
                letterSpacing: -0.5,
              ),
            ),
          ),
        ),
      );
    }
    return Row(mainAxisSize: MainAxisSize.min, children: letters);
  }
}

class _Spark {
  const _Spark({required this.angle, required this.speed, required this.size, required this.gold});

  final double angle;
  final double speed;
  final double size;
  final bool gold;
}

/// Faíscas douradas que saem da logo no impacto.
class _SparksPainter extends CustomPainter {
  const _SparksPainter({required this.sparks, required this.t, required this.centerY});

  final List<_Spark> sparks;
  final double t;
  final double centerY;

  @override
  void paint(Canvas canvas, Size size) {
    if (t <= 0 || t >= 1) return;
    final center = Offset(size.width / 2, centerY);
    final reach = math.min(size.width, size.height);
    final eased = Curves.easeOutCubic.transform(t);
    for (final s in sparks) {
      final dist = s.speed * reach * eased;
      final dx = math.cos(s.angle) * dist;
      final dy = math.sin(s.angle) * dist - 22 * eased; // sobem um pouco
      final alpha = (1 - t) * (t < 0.08 ? t / 0.08 : 1.0);
      final color = (s.gold ? const Color(0xFFF4B000) : const Color(0xFFFFFFFF)).withValues(alpha: alpha.clamp(0.0, 1.0));
      canvas.drawCircle(center + Offset(dx, dy), s.size, Paint()..color = color);
    }
  }

  @override
  bool shouldRepaint(covariant _SparksPainter old) => old.t != t || old.centerY != centerY;
}
