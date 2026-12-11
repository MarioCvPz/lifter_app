part of 'app_store.dart';

/// Cuestionario inicial, plan de entrenamiento, entrenos y rutinas propias.
extension PlanAndWorkoutActions on AppStore {
  /// Guarda el cuestionario inicial y [newPlan]. Devuelve el error, o null.
  Future<String?> completeOnboarding(
    UserProfile profile,
    TrainingPlan newPlan,
  ) async {
    profile
      ..onboardingCompleted = true
      ..daysPerWeek = profile.trainingDays.length;
    final error = await _saveProfileAndPlan(profile, newPlan);
    if (error != null) return 'No se pudieron guardar tus respuestas: $error';
    user = profile;
    plan = newPlan;
    _notify();
    return null;
  }

  /// Guarda el perfil y, si cambia algo que afecta al plan, lo actualiza con
  /// [RoutineGenerator.update], que respeta los cambios del usuario.
  Future<({String? error, List<String> warnings})> saveTrainingProfile(
    UserProfile next,
  ) async {
    next.daysPerWeek = next.trainingDays.length;
    final update = _planUpdateFor(next);
    final error = await _saveProfileAndPlan(next, update?.plan);
    if (error != null) {
      return (
        error: 'No se pudieron guardar los cambios: $error',
        warnings: const <String>[],
      );
    }
    final stepsChanged = user?.stepsGoal != next.stepsGoal;
    user = next;
    if (update != null) plan = update.plan;
    // Sin entrenador, si cambia su objetivo de pasos deja de usarse el que
    // le puso el entrenador anterior.
    if (stepsChanged) _clearCoachStepsGoal();
    _notify();
    return (error: null, warnings: update?.warnings ?? const <String>[]);
  }

  /// Plan nuevo para [next], o null si no hace falta tocarlo.
  PlanUpdate? _planUpdateFor(UserProfile next) {
    final current = plan;
    if (current == null) {
      return PlanUpdate(
        plan: RoutineGenerator.generate(next, exercises),
        warnings: const [],
      );
    }
    final previous = user;
    final unchanged = previous != null && previous.sameTrainingAs(next);
    if (unchanged && !RoutineGenerator.isOutdated(current)) return null;
    return RoutineGenerator.update(current, next, exercises);
  }

  /// En un WriteBatch: se guardan los dos o ninguno.
  Future<String?> _saveProfileAndPlan(
    UserProfile profile,
    TrainingPlan? newPlan,
  ) async {
    try {
      final batch = _db.batch();
      // merge: para no borrar el campo `role`, que no va en toMap().
      batch.set(_userDoc(_uid), profile.toMap(), SetOptions(merge: true));
      if (newPlan != null) batch.set(_planDoc(_uid), newPlan.toMap());
      await batch.commit();
      return null;
    } on FirebaseException catch (e) {
      return e.message ?? e.code;
    }
  }

  void updatePlanDay(PlanDay day) => _savePlanDay(day);

  void _savePlanDay(PlanDay day) {
    final current = plan;
    if (current == null) return;
    final next = current.withDay(day);
    plan = next;
    _notify();
    final uid = _sessionUid;
    if (uid == null) return; // en los tests no hay Firebase
    _save(_planDoc(uid).set(next.toMap()));
  }

  // Las escrituras no se esperan: Firestore las aplica primero en local
  // (los listeners actualizan la UI al momento) y las sube cuando hay red.
  void addWorkout(Workout workout) {
    _save(
      _userDoc(
        _uid,
      ).collection('workouts').doc(workout.id).set(workout.toMap()),
    );
  }

  void addRoutine(Routine routine) {
    _save(
      _userDoc(
        _uid,
      ).collection('routines').doc(routine.id).set(routine.toMap()),
    );
  }

  void deleteRoutine(String id) {
    _myRoutines.removeWhere((r) => r.id == id);
    _notify();
    _save(_userDoc(_uid).collection('routines').doc(id).delete());
  }
}
