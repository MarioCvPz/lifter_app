import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'data/app_store.dart';
import 'screens/auth/login_screen.dart';
import 'screens/onboarding/onboarding_screen.dart';
import 'screens/shell/main_shell.dart';
import 'screens/trainer/trainer_shell.dart';
import 'theme/app_theme.dart';

class LifterApp extends StatefulWidget {
  const LifterApp({super.key, this.store});

  final AppStore? store;

  @override
  State<LifterApp> createState() => _LifterAppState();
}

class _LifterAppState extends State<LifterApp> {
  late final AppStore _store =
      widget.store ??
      (AppStore()
        ..start()
        ..loadThemeMode()
        ..loadTrainerMode());

  @override
  void dispose() {
    if (widget.store == null) {
      _store.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SessionScope(
      store: _store,
      child: ListenableBuilder(
        listenable: _store,
        builder: (context, _) {
          return MaterialApp(
            title: 'LiFTeR+',
            debugShowCheckedModeBanner: false,
            // El tema lo elige el usuario en Editar perfil.
            theme: AppTheme.light(),
            darkTheme: AppTheme.dark(),
            themeMode: _store.themeMode,
            locale: const Locale('es'),
            supportedLocales: const [Locale('es'), Locale('en')],
            localizationsDelegates: const [
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            // Envuelve todas las pantallas (también diálogos y hojas).
            builder: (context, child) =>
                _MaxWidth(child: child ?? const SizedBox.shrink()),
            home: _homeScreen(),
          );
        },
      ),
    );
  }

  Widget _homeScreen() {
    if (_store.loading) return const _LoadingScreen();
    final user = _store.user;
    if (user == null) return const LoginScreen();
    // Con el perfil provisional, el cuestionario aparecería un instante a
    // quien ya lo completó.
    if (!_store.profileLoaded) return const _LoadingScreen();
    if (!user.onboardingCompleted) return const OnboardingScreen();
    // Los entrenadores eligen el modo con el selector "Usuario | Entrenador".
    return _store.inTrainerMode ? const TrainerShell() : const MainShell();
  }
}

/// Limita el ancho de la app y la centra. En el móvil no cambia nada; en
/// una ventana ancha del navegador evita que las tarjetas se estiren.
class _MaxWidth extends StatelessWidget {
  const _MaxWidth({required this.child});

  static const maxWidth = 600.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Los lados usan el fondo más oscuro del tema para que se note dónde
    // empieza la app.
    return ColoredBox(
      color: Theme.of(context).colorScheme.surfaceContainerLowest,
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: maxWidth),
          child: child,
        ),
      ),
    );
  }
}

class _LoadingScreen extends StatelessWidget {
  const _LoadingScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(body: Center(child: CircularProgressIndicator()));
  }
}
