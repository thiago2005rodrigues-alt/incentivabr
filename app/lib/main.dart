import 'package:flutter/material.dart';

import 'data/app_state.dart';
import 'features/onboarding/restore_screen.dart';
import 'features/onboarding/welcome_screen.dart';
import 'features/shell.dart';
import 'services/backend.dart';
import 'services/prefs.dart';
import 'theme/theme.dart';
import 'theme/tokens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final state = AppState();
  // Só leituras locais antes de abrir: nada de esperar a rede aqui.
  state.showIntro = !await Prefs.introSeen();
  state.hiddenCardIds.addAll(await Prefs.hiddenCards());
  var restoring = false;
  try {
    state.backend = await SupabaseBackend.init().timeout(const Duration(seconds: 4));
    restoring = state.backend.hasSession;
  } catch (_) {
    // Sem servidor: o app abre no modo visitante.
  }
  AssetsIndex.load();
  runApp(IncentivaApp(state: state, restoring: restoring));
}

class IncentivaApp extends StatefulWidget {
  const IncentivaApp({super.key, required this.state, this.restoring = false});

  final AppState state;

  /// Há sessão salva: abre a tela de retomada, que busca o perfil e entra.
  final bool restoring;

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
        home: widget.restoring
            ? const RestoreScreen()
            : (widget.state.signedIn ? const AppShell() : const WelcomeScreen()),
      ),
    );
  }
}
