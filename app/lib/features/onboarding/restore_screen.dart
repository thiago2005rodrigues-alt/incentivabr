import 'package:flutter/material.dart';

import '../../data/app_state.dart';
import '../../widgets/mascot.dart';
import '../shell.dart';
import 'welcome_screen.dart';

/// Primeira tela quando há sessão salva: mostra o símbolo enquanto busca o
/// perfil (meio segundo, em geral) e entra direto no app, sem abertura.
class RestoreScreen extends StatefulWidget {
  const RestoreScreen({super.key});

  @override
  State<RestoreScreen> createState() => _RestoreScreenState();
}

class _RestoreScreenState extends State<RestoreScreen> {
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    _restore();
  }

  Future<void> _restore() async {
    final state = AppScope.of(context);
    final acc = await state.backend.restore().timeout(const Duration(seconds: 8), onTimeout: () => null);
    if (acc != null) {
      state.showIntro = false;
      await state.onSignedIn(acc);
    }
    if (!mounted) return;
    Navigator.of(context).pushReplacement(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (_, __, ___) => acc != null ? const AppShell() : const WelcomeScreen(),
        transitionsBuilder: (_, a, __, child) => FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFF0F5A43),
      body: Center(child: LionMark(size: 96)),
    );
  }
}
