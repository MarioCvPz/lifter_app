part of 'app_store.dart';

/// Peso y pasos: un documento por día (pestaña Progreso y Perfil).
extension BodyLogActions on AppStore {
  // --- Peso y pasos (pestaña Progreso y Perfil) ---
  // Un documento por día: si se registra dos veces el mismo día, se
  // sobrescribe. Se puede registrar hoy o un día anterior (ver
  // [validateLogDay]). Como el resto de escrituras, no se espera a
  // Firestore; devuelven el mensaje de error de la validación, o null.

  /// Guarda [kg] como el peso de [day] (hoy si no se indica). Si es el
  /// registro más reciente, también lo pone en el perfil (`weightKg`), para
  /// que las calorías usen el peso más reciente. Un peso de hace unos días
  /// no cambia el perfil si ya hay uno posterior.
  String? saveWeight(double kg, {DateTime? day}) {
    final date = _dateOnly(day ?? DateTime.now());
    final error =
        validateLogDay(date, DateTime.now()) ?? WeightEntry.validate(kg);
    if (error != null) return error;
    final entry = WeightEntry(date: date, kg: kg);
    _putInOrder(weights, entry, (e) => e.date);
    // La lista va de más reciente a más antiguo: si quedó la primera, es
    // la más reciente.
    final isLatest = identical(weights.first, entry);
    if (isLatest) user?.weightKg = kg;
    _notify();
    final uid = _sessionUid;
    if (uid == null) return null; // en los tests no hay Firebase
    // Los dos a la vez: o se guardan el registro y el perfil, o ninguno.
    final batch = _db.batch()
      ..set(
        _userDoc(uid).collection('weights').doc(dayKey(entry.date)),
        entry.toMap(),
      );
    if (isLatest) batch.update(_userDoc(uid), {'weightKg': kg});
    _save(batch.commit());
    return null;
  }

  /// Guarda [count] como los pasos de [day] (hoy si no se indica).
  String? saveSteps(int count, {DateTime? day}) {
    final date = _dateOnly(day ?? DateTime.now());
    final error =
        validateLogDay(date, DateTime.now()) ?? StepsEntry.validate(count);
    if (error != null) return error;
    final entry = StepsEntry(date: date, steps: count);
    _putInOrder(steps, entry, (e) => e.date);
    _notify();
    final uid = _sessionUid;
    if (uid == null) return null;
    _save(
      _userDoc(
        uid,
      ).collection('steps').doc(dayKey(entry.date)).set(entry.toMap()),
    );
    return null;
  }

  /// Borra el peso de ese día. Si era el más reciente, el perfil pasa a
  /// tener el peso del registro anterior (si queda alguno).
  void deleteWeight(DateTime day) {
    final wasLatest =
        weights.isNotEmpty && dayKey(weights.first.date) == dayKey(day);
    weights.removeWhere((e) => dayKey(e.date) == dayKey(day));
    final newLatest = wasLatest && weights.isNotEmpty ? weights.first : null;
    if (newLatest != null) user?.weightKg = newLatest.kg;
    _notify();
    final uid = _sessionUid;
    if (uid == null) return;
    final batch = _db.batch()
      ..delete(_userDoc(uid).collection('weights').doc(dayKey(day)));
    if (newLatest != null) {
      batch.update(_userDoc(uid), {'weightKg': newLatest.kg});
    }
    _save(batch.commit());
  }

  /// El día de [date] a las 00:00.
  static DateTime _dateOnly(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  /// Pone [entry] en [list] en su sitio por fecha (la lista va de la más
  /// reciente a la más antigua) y quita el registro que hubiera del mismo
  /// día. Así la pantalla se actualiza sin esperar al listener.
  static void _putInOrder<T>(
    List<T> list,
    T entry,
    DateTime Function(T) dateOf,
  ) {
    list.removeWhere((e) => dayKey(dateOf(e)) == dayKey(dateOf(entry)));
    // Primera posición cuyo registro es más antiguo que el nuevo.
    final index = list.indexWhere((e) => dateOf(e).isBefore(dateOf(entry)));
    list.insert(index == -1 ? list.length : index, entry);
  }
}
