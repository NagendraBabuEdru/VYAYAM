import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/app_state.dart';
import 'theme/app_theme.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/home/home_shell.dart';

class VyayamApp extends StatelessWidget {
  const VyayamApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Vyayam',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      // Respect the user's font-size setting (many older users run large text)
      // but cap it so cards and tiles can't overflow into unreadable layouts.
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: mq.textScaler.clamp(
              minScaleFactor: 1.0,
              maxScaleFactor: 1.5,
            ),
          ),
          child: child!,
        );
      },
      home: Consumer<AppState>(
        builder: (context, state, _) {
          return state.isOnboarded
              ? const HomeShell()
              : const OnboardingScreen();
        },
      ),
    );
  }
}
