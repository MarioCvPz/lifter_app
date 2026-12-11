part of 'app_store.dart';

/// Preferencias guardadas en el dispositivo: tema claro u oscuro y modo usuario / entrenador.
extension PreferencesActions on AppStore {
  // --- Tema (claro u oscuro) ---

  /// Lee el tema guardado en el dispositivo. Se llama al arrancar la app.
  /// Si no hay nada guardado (o no se puede leer), se queda el oscuro.
  Future<void> loadThemeMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString(AppStore.themeKey);
      themeMode = saved == ThemeMode.light.name
          ? ThemeMode.light
          : ThemeMode.dark;
      _notify();
    } on Exception {
      // Sin acceso al almacenamiento local: se mantiene el tema oscuro.
    }
  }

  /// Cambia el tema al momento y lo guarda para la próxima vez.
  Future<void> setThemeMode(ThemeMode mode) async {
    themeMode = mode;
    _notify();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(AppStore.themeKey, mode.name);
  }

  // --- Modo usuario / entrenador ---

  /// Lee el modo guardado en el dispositivo. Se llama al arrancar la app.
  /// Si no hay nada guardado (o no se puede leer), modo usuario.
  Future<void> loadTrainerMode() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _trainerModeChosen = prefs.getBool(AppStore.trainerModeKey) ?? false;
      _notify();
    } on Exception {
      // Sin acceso al almacenamiento local: se queda en modo usuario.
    }
  }

  /// Cambia de modo al momento y lo guarda para la próxima vez. Solo los
  /// entrenadores pueden pasar a modo entrenador.
  Future<void> setTrainerMode(bool on) async {
    _trainerModeChosen = on && isTrainer;
    _notify();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(AppStore.trainerModeKey, _trainerModeChosen);
  }
}
