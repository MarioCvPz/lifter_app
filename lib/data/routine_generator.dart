import '../models/models.dart';

/// El plan nuevo y los avisos para el usuario ("Hemos cambiado Zancadas por
/// Sentadilla goblet porque ya no tienes mancuernas.").
class PlanUpdate {
  const PlanUpdate({required this.plan, required this.warnings});

  final TrainingPlan plan;
  final List<String> warnings;
}

/// Genera el plan semanal a partir del perfil y el catálogo. Cada regla
/// está en su propio método. No usa nada aleatorio: con el mismo perfil y
/// catálogo devuelve siempre el mismo plan.
class RoutineGenerator {
  RoutineGenerator._();

  // --- Tablas ---

  static const structures = <int, List<PlanDayType>>{
    2: [PlanDayType.fullBodyA, PlanDayType.fullBodyB],
    3: [PlanDayType.push, PlanDayType.legs, PlanDayType.pull],
    4: [PlanDayType.push, PlanDayType.pull, PlanDayType.legs, PlanDayType.arms],
    5: [
      PlanDayType.push,
      PlanDayType.pull,
      PlanDayType.legs,
      PlanDayType.upper,
      PlanDayType.legsB,
    ],
    6: [
      PlanDayType.push,
      PlanDayType.pull,
      PlanDayType.legs,
      PlanDayType.push,
      PlanDayType.pull,
      PlanDayType.legsB,
    ],
  };

  /// Excepción: un principiante con 3 días hace tres full body.
  static const beginnerThreeDays = [
    PlanDayType.fullBodyA,
    PlanDayType.fullBodyB,
    PlanDayType.fullBodyC,
  ];

  /// Por orden de prioridad: se usan los primeros según [slotsByMinutes].
  static const dayPatterns = <PlanDayType, List<MovementPattern>>{
    PlanDayType.fullBodyA: [
      MovementPattern.squat,
      MovementPattern.horizontalPush,
      MovementPattern.verticalPull,
      MovementPattern.hinge,
      MovementPattern.lateralDelt,
      MovementPattern.core,
      MovementPattern.biceps,
      MovementPattern.triceps,
    ],
    PlanDayType.fullBodyB: [
      MovementPattern.hinge,
      MovementPattern.verticalPush,
      MovementPattern.horizontalPull,
      MovementPattern.unilateral,
      MovementPattern.chestIsolation,
      MovementPattern.core,
      MovementPattern.triceps,
      MovementPattern.biceps,
    ],
    PlanDayType.fullBodyC: [
      MovementPattern.squat,
      MovementPattern.horizontalPull,
      MovementPattern.horizontalPush,
      MovementPattern.glute,
      MovementPattern.rearDelt,
      MovementPattern.core,
      MovementPattern.hamstringIsolation,
      MovementPattern.biceps,
    ],
    PlanDayType.push: [
      MovementPattern.horizontalPush,
      MovementPattern.horizontalPush,
      MovementPattern.verticalPush,
      MovementPattern.chestIsolation,
      MovementPattern.lateralDelt,
      MovementPattern.triceps,
      MovementPattern.triceps,
      MovementPattern.core,
    ],
    PlanDayType.pull: [
      MovementPattern.verticalPull,
      MovementPattern.horizontalPull,
      MovementPattern.horizontalPull,
      MovementPattern.verticalPull,
      MovementPattern.rearDelt,
      MovementPattern.biceps,
      MovementPattern.biceps,
      MovementPattern.core,
    ],
    PlanDayType.legs: [
      MovementPattern.squat,
      MovementPattern.hinge,
      MovementPattern.unilateral,
      MovementPattern.quadIsolation,
      MovementPattern.hamstringIsolation,
      MovementPattern.calf,
      MovementPattern.core,
      MovementPattern.glute,
    ],
    PlanDayType.legsB: [
      MovementPattern.hinge,
      MovementPattern.squat,
      MovementPattern.glute,
      MovementPattern.hamstringIsolation,
      MovementPattern.unilateral,
      MovementPattern.calf,
      MovementPattern.core,
      MovementPattern.quadIsolation,
    ],
    PlanDayType.upper: [
      MovementPattern.horizontalPush,
      MovementPattern.horizontalPull,
      MovementPattern.verticalPush,
      MovementPattern.verticalPull,
      MovementPattern.lateralDelt,
      MovementPattern.biceps,
      MovementPattern.triceps,
      MovementPattern.chestIsolation,
    ],
    PlanDayType.arms: [
      MovementPattern.biceps,
      MovementPattern.triceps,
      MovementPattern.biceps,
      MovementPattern.triceps,
      MovementPattern.lateralDelt,
      MovementPattern.rearDelt,
      MovementPattern.biceps,
      MovementPattern.core,
    ],
  };

  static const slotsByMinutes = <int, int>{45: 5, 60: 6, 90: 8};

  // Repeticiones (mínimo y máximo).
  static const strengthReps = (min: 4, max: 6);
  static const hypertrophyReps = (min: 8, max: 12);
  static const enduranceReps = (min: 10, max: 15);

  // Descanso entre series, en segundos.
  static const strengthRest = 150;
  static const hypertrophyRest = 90;
  static const enduranceRest = 60;

  static const beginnerSets = 3;
  static const compoundSets = 4;
  static const isolationSets = 3;

  static const inclineWord = 'inclinado';

  // En el gimnasio: primero material de gimnasio, luego peso corporal y las
  // bandas nunca.
  static const gymEquipment = [
    'Barra',
    'Mancuernas',
    'Máquinas',
    'Polea',
    'Barra de dominadas',
  ];
  static const bodyweightEquipment = 'Peso corporal';

  /// Los planes generados antes de esta fecha se actualizan la próxima vez
  /// que el usuario guarde sus ajustes. Si cambian las reglas, hay que moverla
  /// (al día siguiente del cambio).
  static final rulesDate = DateTime(2026, 11, 12);

  static bool isOutdated(TrainingPlan plan) =>
      plan.generatedAt.isBefore(rulesDate);

  // --- Generador ---

  /// [now] permite fijar la fecha en los tests.
  static TrainingPlan generate(
    UserProfile profile,
    List<Exercise> catalog, {
    DateTime? now,
  }) {
    final types = structure(profile);
    final weekdays = trainingWeekdays(profile);
    // Para no repetir ejercicios si un tipo de día sale dos veces.
    final usedByType = <PlanDayType, Set<String>>{};
    final days = <PlanDay>[];

    for (var i = 0; i < types.length && i < weekdays.length; i++) {
      final type = types[i];
      final usedInWeek = usedByType.putIfAbsent(type, () => {});
      final exercises = buildDay(type, profile, catalog, usedInWeek);
      usedInWeek.addAll([for (final e in exercises) e.id]);
      days.add(
        PlanDay(
          weekday: weekdays[i],
          type: type,
          exercises: [for (final e in exercises) prescribe(e, profile)],
        ),
      );
    }
    return TrainingPlan(generatedAt: now ?? DateTime.now(), days: days);
  }

  // --- Reglas ---

  /// Regla 1: tipos de día según los días elegidos (de 2 a 6).
  static List<PlanDayType> structure(UserProfile profile) {
    final days = profile.trainingDays.length.clamp(2, 6);
    if (days == 3 && profile.experience == Routine.levels.first) {
      return beginnerThreeDays;
    }
    // Siempre existe: [days] está entre 2 y 6, que son las claves.
    return structures[days] ?? const [];
  }

  /// Regla 5: el primer tipo de día va al primer día elegido, y así.
  static List<int> trainingWeekdays(UserProfile profile) {
    return {...profile.trainingDays}.toList()..sort();
  }

  /// Regla 2: usa la fila más alta que no pase de los minutos (30 cuenta
  /// como 45).
  static int slotCount(int minutes) {
    var count = slotsByMinutes.values.first;
    for (final entry in slotsByMinutes.entries) {
      if (minutes >= entry.key) count = entry.value;
    }
    return count;
  }

  static List<MovementPattern> slots(PlanDayType type, int minutes) {
    final patterns = dayPatterns[type] ?? const <MovementPattern>[];
    return patterns.take(slotCount(minutes)).toList();
  }

  /// Rellena cada hueco y pone los multiarticulares antes que los de
  /// aislamiento.
  static List<Exercise> buildDay(
    PlanDayType type,
    UserProfile profile,
    List<Exercise> catalog,
    Set<String> usedInWeek,
  ) {
    final chosen = <Exercise>[];
    MovementPattern? lastPattern;
    Exercise? lastPick;

    for (final pattern in slots(type, profile.sessionMinutes)) {
      // Dos huecos seguidos de empuje horizontal: uno plano y otro
      // inclinado si se puede.
      final pairedWith =
          pattern == MovementPattern.horizontalPush && pattern == lastPattern
          ? lastPick
          : null;
      final pick = pickExercise(
        pattern,
        profile,
        catalog,
        usedToday: {for (final e in chosen) e.id},
        usedInWeek: usedInWeek,
        pairedWith: pairedWith,
      );
      lastPattern = pattern;
      lastPick = pick;
      if (pick != null) chosen.add(pick); // sin candidato, se salta
    }
    return compoundsFirst(chosen);
  }

  /// Regla 3: elige el ejercicio de un hueco, o null si no hay ninguno.
  /// El nivel se ignora si no hay nada; el material y las lesiones, nunca.
  /// Prefiere uno no usado en el otro día del mismo tipo y que varíe el
  /// ángulo respecto a [pairedWith].
  static Exercise? pickExercise(
    MovementPattern pattern,
    UserProfile profile,
    List<Exercise> catalog, {
    Set<String> usedToday = const {},
    Set<String> usedInWeek = const {},
    Exercise? pairedWith,
  }) {
    var options = candidates(pattern, profile, catalog, exclude: usedToday);
    if (options.isEmpty) {
      options = candidates(
        pattern,
        profile,
        catalog,
        exclude: usedToday,
        ignoreLevel: true,
      );
    }
    if (options.isEmpty) return null;

    bool newThisWeek(Exercise e) => !usedInWeek.contains(e.id);
    bool variesAngle(Exercise e) =>
        pairedWith == null || isIncline(e) != isIncline(pairedWith);

    return _firstWhere(options, (e) => newThisWeek(e) && variesAngle(e)) ??
        _firstWhere(options, newThisWeek) ??
        _firstWhere(options, variesAngle) ??
        options.first;
  }

  /// Los que el usuario puede hacer, sin [exclude], ordenados por preferencia.
  static List<Exercise> candidates(
    MovementPattern pattern,
    UserProfile profile,
    List<Exercise> catalog, {
    Set<String> exclude = const {},
    bool ignoreLevel = false,
  }) {
    final valid = [
      for (final e in catalog)
        if (e.pattern == pattern &&
            !exclude.contains(e.id) &&
            isDoable(e, profile) &&
            (ignoreLevel || levelAllowed(e, profile)))
          e,
    ];
    return byPreference(preferPlaceEquipment(valid, profile), profile);
  }

  /// En el gimnasio se queda con [gymEquipment] o, si no hay, peso corporal.
  /// En casa y al aire libre no cambia nada.
  static List<Exercise> preferPlaceEquipment(
    List<Exercise> valid,
    UserProfile profile,
  ) {
    if (profile.trainingPlace != TrainingPlace.gym) return valid;
    final gym = [
      for (final e in valid)
        if (gymEquipment.contains(e.equipment)) e,
    ];
    if (gym.isNotEmpty) return gym;
    return [
      for (final e in valid)
        if (e.equipment == bodyweightEquipment) e,
    ];
  }

  /// Multiarticulares primero y, dentro de cada grupo, por nivel ([byLevel]).
  static List<Exercise> byPreference(
    List<Exercise> exercises,
    UserProfile profile,
  ) => [
    ...byLevel(exercises.where((e) => e.isCompound), profile),
    ...byLevel(exercises.where((e) => !e.isCompound), profile),
  ];

  /// Primero el nivel del usuario, luego los inferiores (y los superiores
  /// solo si se ignoró el nivel). Se agrupa a mano porque `sort` no es
  /// estable.
  static List<Exercise> byLevel(
    Iterable<Exercise> exercises,
    UserProfile profile,
  ) {
    final ranks = {for (final e in exercises) levelRank(e, profile)}.toList()
      ..sort();
    return [
      for (final rank in ranks)
        for (final e in exercises)
          if (levelRank(e, profile) == rank) e,
    ];
  }

  /// 0 = mismo nivel, 1 = uno por debajo... Los superiores van al final.
  static int levelRank(Exercise exercise, UserProfile profile) {
    final below = _userLevel(profile) - Routine.levels.indexOf(exercise.level);
    return below >= 0 ? below : Routine.levels.length - below;
  }

  /// Material y lesiones: estas condiciones nunca se ignoran.
  static bool isDoable(Exercise exercise, UserProfile profile) =>
      whyNotDoable(exercise, profile) == null;

  /// Para los avisos ("porque ya no tienes mancuernas"), o null si puede.
  static String? whyNotDoable(Exercise exercise, UserProfile profile) {
    if (!profile.equipment.contains(exercise.equipment)) {
      return 'porque ya no tienes ${exercise.equipment.toLowerCase()}';
    }
    for (final zone in exercise.stressedZones) {
      if (profile.injuries.contains(zone)) {
        return 'porque carga una zona lesionada (${zone.toLowerCase()})';
      }
    }
    return null;
  }

  static bool levelAllowed(Exercise exercise, UserProfile profile) =>
      Routine.levels.indexOf(exercise.level) <= _userLevel(profile);

  /// 0 = principiante. Si no se sabe, intermedio.
  static int _userLevel(UserProfile profile) {
    final index = Routine.levels.indexOf(profile.experience);
    return index < 0 ? 1 : index;
  }

  static bool isIncline(Exercise exercise) =>
      exercise.name.toLowerCase().contains(inclineWord);

  static List<Exercise> compoundsFirst(List<Exercise> exercises) => [
    ...exercises.where((e) => e.isCompound),
    ...exercises.where((e) => !e.isCompound),
  ];

  /// Regla 4: series, repeticiones y descanso según objetivo y nivel.
  static PlanExercise prescribe(
    Exercise exercise,
    UserProfile profile, {
    bool isCustom = false,
  }) {
    final reps = repRange(profile.goal, exercise.isCompound);
    return PlanExercise(
      exercise: exercise,
      sets: setsFor(exercise, profile),
      minReps: reps.min,
      maxReps: reps.max,
      restSeconds: restFor(profile.goal),
      isCustom: isCustom,
    );
  }

  /// En fuerza, los de aislamiento usan el rango de hipertrofia.
  static ({int min, int max}) repRange(TrainingGoal goal, bool isCompound) {
    return switch (goal) {
      TrainingGoal.strength => isCompound ? strengthReps : hypertrophyReps,
      TrainingGoal.muscleGain ||
      TrainingGoal.bodyRecomposition => hypertrophyReps,
      TrainingGoal.fatLoss || TrainingGoal.generalHealth => enduranceReps,
    };
  }

  static int restFor(TrainingGoal goal) {
    return switch (goal) {
      TrainingGoal.strength => strengthRest,
      TrainingGoal.muscleGain ||
      TrainingGoal.bodyRecomposition => hypertrophyRest,
      TrainingGoal.fatLoss || TrainingGoal.generalHealth => enduranceRest,
    };
  }

  /// 3 para principiante; si no, 4 en multiarticulares y 3 en aislamiento.
  static int setsFor(Exercise exercise, UserProfile profile) {
    if (profile.experience == Routine.levels.first) return beginnerSets;
    return exercise.isCompound ? compoundSets : isolationSets;
  }

  // --- Actualizar el plan ---

  /// Plan nuevo para [profile] que mantiene los cambios del usuario en
  /// [current]: lo que quitó no vuelve y lo que añadió o sustituyó se pasa al
  /// día del mismo tipo. Si un ejercicio suyo ya no se puede hacer, se cambia
  /// por otro del mismo patrón; si su tipo de día ya no existe, va al primer
  /// día con su patrón.
  static PlanUpdate update(
    TrainingPlan current,
    UserProfile profile,
    List<Exercise> catalog, {
    DateTime? now,
  }) {
    final base = generate(profile, catalog, now: now);
    // Copias modificables: PlanDay es inmutable.
    final exercisesByDay = [
      for (final d in base.days) [...d.exercises],
    ];
    final removedByDay = List.generate(base.days.length, (_) => <String>{});
    final warnings = <String>[];

    for (final (oldIndex, oldDay) in current.days.indexed) {
      final target = _sameTypeDay(base, current, oldIndex);
      if (target != null) {
        removedByDay[target].addAll(oldDay.removedExerciseIds);
        exercisesByDay[target].removeWhere(
          (e) => oldDay.removedExerciseIds.contains(e.exercise.id),
        );
      }
      for (final custom in oldDay.exercises.where((e) => e.isCustom)) {
        final exercise = custom.exercise;
        // Si su tipo de día ya no existe, el primero con su patrón.
        final day = target ?? _dayWithPattern(base, exercise.pattern);
        if (day == null) {
          warnings.add(
            'Hemos quitado ${exercise.name} porque ya no tienes día de '
            '${oldDay.name}.',
          );
          continue;
        }
        final kept = _keepCustom(
          exercise,
          profile,
          catalog,
          // No se elige un sustituto que ya esté en el día ni uno que el
          // usuario haya quitado.
          {
            for (final e in exercisesByDay[day]) e.exercise.id,
            ...removedByDay[day],
          },
          warnings,
        );
        if (kept == null) continue;
        if (target == null) {
          warnings.add(
            'Hemos movido ${kept.name} al ${_dayLabel(base.days[day])} '
            'porque ya no tienes día de ${oldDay.name}.',
          );
        }
        _addCustom(exercisesByDay[day], kept, profile);
      }
    }

    final days = [
      for (final (i, d) in base.days.indexed)
        PlanDay(
          weekday: d.weekday,
          type: d.type,
          exercises: _compoundsFirstInPlan(exercisesByDay[i]),
          removedExerciseIds: removedByDay[i].toList(),
        ),
    ];
    return PlanUpdate(
      plan: TrainingPlan(generatedAt: base.generatedAt, days: days),
      warnings: warnings,
    );
  }

  /// El día del mismo tipo y la misma vez en la semana (segundo Empuje con
  /// segundo Empuje), o el primero de ese tipo. Null si el tipo ha desaparecido.
  static int? _sameTypeDay(TrainingPlan base, TrainingPlan old, int oldIndex) {
    final type = old.days[oldIndex].type;
    final occurrence = old.days
        .take(oldIndex)
        .where((d) => d.type == type)
        .length;
    final sameType = [
      for (final (i, d) in base.days.indexed)
        if (d.type == type) i,
    ];
    if (sameType.isEmpty) return null;
    return occurrence < sameType.length ? sameType[occurrence] : sameType.first;
  }

  static int? _dayWithPattern(TrainingPlan plan, MovementPattern pattern) {
    for (final (i, d) in plan.days.indexed) {
      final patterns = dayPatterns[d.type] ?? const <MovementPattern>[];
      if (patterns.contains(pattern)) return i;
    }
    return null;
  }

  /// El ejercicio si aún lo puede hacer; si no, otro del mismo patrón (con
  /// aviso), o null si no hay ninguno.
  static Exercise? _keepCustom(
    Exercise exercise,
    UserProfile profile,
    List<Exercise> catalog,
    Set<String> exclude,
    List<String> warnings,
  ) {
    final reason = whyNotDoable(exercise, profile);
    if (reason == null) return exercise;
    final replacement = pickExercise(
      exercise.pattern,
      profile,
      catalog,
      usedToday: exclude,
    );
    warnings.add(
      replacement == null
          ? 'Hemos quitado ${exercise.name} $reason.'
          : 'Hemos cambiado ${exercise.name} por ${replacement.name} $reason.',
    );
    return replacement;
  }

  /// Si el generador ya lo había puesto, solo lo marca como del usuario.
  static void _addCustom(
    List<PlanExercise> dayExercises,
    Exercise exercise,
    UserProfile profile,
  ) {
    dayExercises.removeWhere((e) => e.exercise.id == exercise.id);
    dayExercises.add(prescribe(exercise, profile, isCustom: true));
  }

  static List<PlanExercise> _compoundsFirstInPlan(List<PlanExercise> list) => [
    ...list.where((e) => e.exercise.isCompound),
    ...list.where((e) => !e.exercise.isCompound),
  ];

  /// "día de Pierna (miércoles)".
  static String _dayLabel(PlanDay day) =>
      'día de ${day.name} (${day.weekdayName.toLowerCase()})';

  // --- Sugeridos ---

  /// Ejercicios de los patrones del día que quedaron fuera por los minutos,
  /// sin los que ya están ni los que el usuario quitó.
  static List<Exercise> suggestionsFor(
    PlanDay day,
    UserProfile profile,
    List<Exercise> catalog,
  ) {
    final patterns = dayPatterns[day.type] ?? const <MovementPattern>[];
    final leftOut = patterns.skip(slotCount(profile.sessionMinutes)).toSet();
    final exclude = {
      for (final e in day.exercises) e.exercise.id,
      ...day.removedExerciseIds,
    };
    return [
      for (final pattern in leftOut)
        ...candidates(pattern, profile, catalog, exclude: exclude),
    ];
  }

  static Exercise? _firstWhere(
    List<Exercise> list,
    bool Function(Exercise) test,
  ) {
    for (final e in list) {
      if (test(e)) return e;
    }
    return null;
  }
}
