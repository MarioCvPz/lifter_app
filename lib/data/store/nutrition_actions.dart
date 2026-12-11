part of 'app_store.dart';

/// Comidas y agua del día.
extension NutritionActions on AppStore {
  void addNutrition(NutritionEntry entry) {
    _save(
      _userDoc(_uid).collection('nutrition').doc(entry.id).set(entry.toMap()),
    );
  }

  void removeNutrition(String id) {
    _save(_userDoc(_uid).collection('nutrition').doc(id).delete());
  }

  /// Suma (o resta, con [ml] negativo) agua al día de hoy. Nunca baja de 0.
  void addWater(int ml) {
    waterMl = (waterMl + ml).clamp(0, 20000);
    _notify();
    final uid = _sessionUid;
    if (uid == null) return;
    _save(
      _waterDoc(
        uid,
        DateTime.now(),
      ).set({'ml': waterMl, 'date': Timestamp.now()}),
    );
  }
}
