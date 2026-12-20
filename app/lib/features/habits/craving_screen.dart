import 'dart:async';

import 'package:flutter/material.dart';
import 'package:phosphor_flutter/phosphor_flutter.dart';

import '../../data/app_state.dart';
import '../../data/models.dart';
import '../../domain/money.dart';
import '../../theme/tokens.dart';
import '../../widgets/common.dart';
import 'habit_panel.dart';

/// SOS: quando a vontade aperta. Respiração guiada, lembretes práticos e o
/// quanto a pessoa já conquistou. A vontade forte costuma durar poucos minutos.
class CravingScreen extends StatefulWidget {
  const CravingScreen({super.key, required this.missionId});

  final String missionId;

  @override
  State<CravingScreen> createState() => _CravingScreenState();
}

class _CravingScreenState extends State<CravingScreen> with SingleTickerProviderStateMixin {
  // Um ciclo: inspira 4 s, segura 4 s, solta 6 s.
  late final AnimationController _breath = AnimationController(vsync: this, duration: const Duration(seconds: 14));
  Timer? _timer;
  int _seconds = 180;

  static const _tips = [
    (PhosphorIconsRegular.drop, 'Beba um copo de água bem devagar.'),
    (PhosphorIconsRegular.personSimpleWalk, 'Dê uma volta de 5 minutos.'),
    (PhosphorIconsRegular.chatCircle, 'Mande mensagem para alguém de confiança.'),
    (PhosphorIconsRegular.forkKnife, 'Mastigue algo: uma fruta, uma cenoura, um chiclete.'),
  ];

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (_seconds <= 0) {
        _timer?.cancel();
        return;
      }
      setState(() => _seconds--);
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!MediaQuery.of(context).disableAnimations && !_breath.isAnimating) _breath.repeat();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _breath.dispose();
    super.dispose();
  }

  (String, double) _phase(double v) {
    final s = v * 14;
    if (s < 4) return ('Inspire…', 0.55 + 0.45 * Curves.easeInOut.transform(s / 4));
    if (s < 8) return ('Segure…', 1.0);
    return ('Solte devagar…', 1.0 - 0.45 * Curves.easeInOut.transform((s - 8) / 6));
  }

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    final m = state.byId(widget.missionId);
    final saved = m.streak * m.habitDailyCostCents;
    final mm = (_seconds ~/ 60).toString();
    final ss = (_seconds % 60).toString().padLeft(2, '0');
    return Scaffold(
      appBar: AppBar(title: const Text('Respira comigo')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(Space.l, Space.s, Space.l, Space.xxl),
        children: [
          Constrained(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'A vontade vem como uma onda: sobe, chega no pico e passa. Costuma durar poucos minutos.',
                  textAlign: TextAlign.center,
                  style: ts(16, color: C.ink2, height: 1.45),
                ),
                const SizedBox(height: Space.xl),
                Center(
                  child: AnimatedBuilder(
                    animation: _breath,
                    builder: (context, _) {
                      final (label, scale) = _phase(_breath.value);
                      return SizedBox.square(
                        dimension: 230,
                        child: Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 230 * scale,
                              height: 230 * scale,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: C.mataSoft),
                            ),
                            Container(
                              width: 150 * scale,
                              height: 150 * scale,
                              decoration: BoxDecoration(shape: BoxShape.circle, color: C.mata.withValues(alpha: 0.85)),
                            ),
                            Text(label, style: ts(18, weight: FontWeight.w800, color: C.onPrimary)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: Space.l),
                Center(
                  child: Text(
                    _seconds > 0 ? 'Fique comigo por mais $mm:$ss' : 'Você passou pela onda. Muito bem!',
                    style: ts(17, weight: FontWeight.w700, tabular: true),
                  ),
                ),
                const SizedBox(height: Space.xl),
                if (m.habit != null && saved > 0)
                  SupportNote(
                    'Você está há ${m.streak} ${m.streak == 1 ? 'dia' : 'dias'} firme e já guardou ${formatBRL(saved)}. '
                    'Isso é seu, e ninguém tira.',
                    icon: PhosphorIconsRegular.trophy,
                  ),
                const SectionHeader('Enquanto isso'),
                AppCard(
                  child: Column(
                    children: [
                      for (final (icon, text) in _tips)
                        Padding(
                          padding: const EdgeInsets.symmetric(vertical: 6),
                          child: Row(
                            children: [
                              Icon(icon, color: C.mata),
                              const SizedBox(width: Space.m),
                              Expanded(child: Text(text, style: ts(15, height: 1.35))),
                            ],
                          ),
                        ),
                    ],
                  ),
                ),
                if (m.habit != null) ...[
                  const SizedBox(height: Space.m),
                  SupportNote(m.habit!.helpLine, icon: PhosphorIconsRegular.handHeart, color: C.cofreSoft),
                ],
                const SizedBox(height: Space.xl),
                FilledButton.icon(
                  onPressed: () {
                    final messenger = ScaffoldMessenger.of(context);
                    Navigator.of(context).pop();
                    messenger.showSnackBar(
                      const SnackBar(content: Text('Isso! Você venceu essa. Cada vez fica um pouco mais fácil.')),
                    );
                  },
                  style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                  icon: const Icon(PhosphorIconsRegular.check),
                  label: const Text('Passou, estou bem'),
                ),
                const SizedBox(height: Space.s),
                if (m.habit != null && !m.closed && !m.finished)
                  OutlinedButton(
                    onPressed: () async {
                      final slipped = await confirmSlip(context, m);
                      if (slipped && context.mounted) Navigator.of(context).pop();
                    },
                    style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54)),
                    child: const Text('Tive uma recaída'),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Atalho usado pelo menu: abre o SOS da primeira missão de hábito ativa.
Mission? firstActiveHabit(AppState state) =>
    state.activeMissions.where((m) => m.habit != null).firstOrNull;
