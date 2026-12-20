import 'package:flutter/material.dart';

import 'data/app_state.dart';
import 'features/onboarding/welcome_screen.dart';
import 'theme/theme.dart';
import 'theme/tokens.dart';

void main() {
  runApp(IncentivaApp(state: AppState()));
}

class IncentivaApp extends StatefulWidget {
  const IncentivaApp({super.key, required this.state});

  final AppState state;

  @override
  State<IncentivaApp> createState() => _IncentivaAppState();
}

class _IncentivaAppState extends State<IncentivaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    widget.state.addListener(_onState);
    C.use(_resolve());
  }

  @override
  void dispose() {
    widget.state.removeListener(_onState);
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  /// Tema do sistema mudou (claro/escuro): só importa no modo automático.
  @override
  void didChangePlatformBrightness() => _onState();

  Palette _resolve() {
    final id = widget.state.themeId;
    if (id != 'auto') return Palettes.byId(id);
    final dark = WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.dark;
    return dark ? Palettes.noite : Palettes.mata;
  }

  void _onState() {
    final next = _resolve();
    if (next.id == C.palette.id) return;
    C.use(next);
    setState(() {});
    // As cores `C.*` são lidas direto pelos widgets, então reconstruímos tudo
    // uma vez para a troca de tema aparecer em todas as telas abertas.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      void rebuild(Element el) {
        el.markNeedsBuild();
        el.visitChildren(rebuild);
      }

      (context as Element).visitChildren(rebuild);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: widget.state,
      child: MaterialApp(
        title: 'Incentiva BR',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(C.palette),
        themeAnimationDuration: Duration.zero,
        home: const WelcomeScreen(),
      ),
    );
  }
}
