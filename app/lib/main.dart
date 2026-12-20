import 'package:flutter/material.dart';

import 'data/app_state.dart';
import 'features/onboarding/welcome_screen.dart';
import 'theme/theme.dart';

void main() {
  runApp(IncentivaApp(state: AppState()));
}

class IncentivaApp extends StatelessWidget {
  const IncentivaApp({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: MaterialApp(
        title: 'Incentiva BR',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const WelcomeScreen(),
      ),
    );
  }
}
