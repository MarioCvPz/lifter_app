part of 'app_store.dart';

/// Lado del cliente: pedir entrenador, dejarlo y sus objetivos ("Mi entrenador", en Perfil).
extension MyTrainerActions on AppStore {
  // --- Entrenador: lado del cliente ("Mi entrenador", en Perfil) ---

  /// Lo que ve el cliente: sin entrenador, solicitud pendiente o vinculado.
  MyTrainerState get myTrainerState => TrainerLinkRules.stateOf(myTrainerLink);

  /// True si un entrenador ha aceptado mi solicitud. Solo entonces se ven
  /// sus notas en los ejercicios.
  bool get hasAcceptedTrainer => myTrainerLink?.isAccepted ?? false;

  /// Envía una solicitud al entrenador de [text] (el código que ha escrito
  /// el usuario). Espera a Firestore para poder decir si el código no
  /// existe. Devuelve el mensaje de error, o null si se envió.
  Future<String?> sendTrainerRequest(String text) async {
    final code = TrainerCode.normalize(text);
    final error = TrainerLinkRules.validateRequest(
      code: code,
      current: myTrainerLink,
    );
    if (error != null) return error;
    final uid = _sessionUid;
    if (uid == null) return 'No hay sesión.';
    try {
      final data = (await _codeDoc(code).get()).data();
      if (data == null) return TrainerLinkRules.codeNotFound;
      final trainerId = data['trainerId'] as String? ?? '';
      if (trainerId == uid) return TrainerLinkRules.ownCode;
      final link = TrainerLinkRules.newRequest(
        clientId: uid,
        clientName: user?.name ?? '',
        trainerId: trainerId,
        trainerName: data['trainerName'] as String? ?? 'Entrenador',
        code: code,
      );
      await _linkDoc(uid).set(link.toMap());
      myTrainerLink = link;
      _notify();
      return null;
    } on FirebaseException catch (e) {
      return 'No se pudo enviar la solicitud: ${e.message ?? e.code}';
    }
  }

  /// Cancela mi solicitud o me desvinculo de mi entrenador. Lo que me puso
  /// (objetivos y ejercicios) se queda; sus notas dejan de verse.
  void leaveTrainer() {
    myTrainerLink = null;
    _notify();
    final uid = _sessionUid;
    if (uid == null) return;
    _save(_linkDoc(uid).delete());
  }

  /// "Volver al automático": deja de usar los objetivos que puso un
  /// entrenador. Solo si ya no tengo entrenador (mientras lo tengo, los
  /// cambia él; las reglas tampoco lo permiten).
  void resetMyCoachSettings() {
    if (hasAcceptedTrainer) return;
    coachSettings = null;
    _notify();
    final uid = _sessionUid;
    if (uid == null) return;
    _save(_coachDoc(uid).delete());
  }

  /// Quita solo el objetivo de pasos del entrenador (cuando ya no tengo
  /// entrenador y pongo el mío en Ajustes).
  void _clearCoachStepsGoal() {
    final coach = coachSettings;
    if (hasAcceptedTrainer || coach == null || coach.stepsGoal == null) return;
    final next = CoachSettings(kcalTarget: coach.kcalTarget);
    if (next.isEmpty) {
      resetMyCoachSettings();
      return;
    }
    coachSettings = next;
    final uid = _sessionUid;
    if (uid == null) return;
    _save(_coachDoc(uid).set(next.toMap()));
  }
}
