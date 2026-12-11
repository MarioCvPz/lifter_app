part of 'models.dart';

// Plan de entrenamiento generado para el usuario (`users/{uid}/plan/current`).

/// Los patrones de cada tipo están en `RoutineGenerator`.
enum PlanDayType {
  fullBodyA('Full body A'),
  fullBodyB('Full body B'),
  fullBodyC('Full body C'),
  push('Empuje'),
  pull('Tirón'),
  legs('Pierna'),
  legsB('Pierna B'),
  upper('Torso'),
  arms('Brazos');

  const PlanDayType(this.label);
  final String label;

  static PlanDayType fromName(String? name) {
    return PlanDayType.values.firstWhere(
      (type) => type.name == name,
      orElse: () => PlanDayType.fullBodyA,
    );
  }
}

class PlanExercise {
  const PlanExercise({
    required this.exercise,
    required this.sets,
    required this.minReps,
    required this.maxReps,
    required this.restSeconds,
    this.isCustom = false,
    this.byTrainer = false,
    this.trainerNote,
  });

  /// Copia, como en los entrenos: si el admin cambia o borra el ejercicio,
  /// el plan se sigue viendo bien.
  final Exercise exercise;
  final int sets;
  final int minReps;
  final int maxReps;
  final int restSeconds;

  /// True si lo ha añadido o sustituido el usuario (o su entrenador): se
  /// conserva al actualizar el plan.
  final bool isCustom;

  /// True si lo ha añadido o cambiado el entrenador. Siempre va con
  /// [isCustom], para que el generador no lo quite.
  final bool byTrainer;

  /// Nota del entrenador para este ejercicio, o null si no hay.
  final String? trainerNote;

  /// Copia con los campos indicados cambiados. [trainerNote] usa una
  /// función para poder ponerlo a null (borrar la nota):
  /// `copyWith(trainerNote: () => null)`.
  PlanExercise copyWith({
    int? sets,
    int? minReps,
    int? maxReps,
    int? restSeconds,
    bool? isCustom,
    bool? byTrainer,
    String? Function()? trainerNote,
  }) => PlanExercise(
    exercise: exercise,
    sets: sets ?? this.sets,
    minReps: minReps ?? this.minReps,
    maxReps: maxReps ?? this.maxReps,
    restSeconds: restSeconds ?? this.restSeconds,
    isCustom: isCustom ?? this.isCustom,
    byTrainer: byTrainer ?? this.byTrainer,
    trainerNote: trainerNote == null ? this.trainerNote : trainerNote(),
  );

  factory PlanExercise.fromMap(Map<String, dynamic> m) => PlanExercise(
    exercise: Exercise.fromMap(Map<String, dynamic>.from(m['exercise'])),
    sets: (m['sets'] as num?)?.toInt() ?? 3,
    minReps: (m['minReps'] as num?)?.toInt() ?? 8,
    maxReps: (m['maxReps'] as num?)?.toInt() ?? 12,
    restSeconds: (m['restSeconds'] as num?)?.toInt() ?? 90,
    isCustom: m['isCustom'] as bool? ?? false,
    // Los planes de antes del entrenador no tienen estos campos.
    byTrainer: m['byTrainer'] as bool? ?? false,
    trainerNote: m['trainerNote'] as String?,
  );

  Map<String, dynamic> toMap() => {
    'exercise': exercise.toMap(),
    'sets': sets,
    'minReps': minReps,
    'maxReps': maxReps,
    'restSeconds': restSeconds,
    'isCustom': isCustom,
    'byTrainer': byTrainer,
    'trainerNote': trainerNote,
  };
}

class PlanDay {
  const PlanDay({
    required this.weekday,
    required this.type,
    required this.exercises,
    this.removedExerciseIds = const [],
  });

  /// 1 = lunes … 7 = domingo.
  final int weekday;
  final PlanDayType type;
  final List<PlanExercise> exercises;

  /// No vuelven al actualizar el plan.
  final List<String> removedExerciseIds;

  String get name => type.label;

  String get weekdayName =>
      ProfileOptions.weekdayNames[weekday.clamp(1, 7) - 1];

  String get title => '$weekdayName · $name';

  bool contains(String exerciseId) =>
      exercises.any((e) => e.exercise.id == exerciseId);

  // PlanDay es inmutable: los cambios devuelven un día nuevo.

  /// Si lo había quitado antes, deja de estar quitado.
  PlanDay withExercise(PlanExercise added) => _copy(
    exercises: [...exercises, added],
    removed: removedExerciseIds.where((id) => id != added.exercise.id),
  );

  PlanDay withoutExercise(String exerciseId) => _copy(
    exercises: exercises.where((e) => e.exercise.id != exerciseId),
    removed: {...removedExerciseIds, exerciseId},
  );

  /// El antiguo cuenta como quitado.
  PlanDay replacing(String oldId, PlanExercise replacement) => _copy(
    exercises: [
      for (final e in exercises) e.exercise.id == oldId ? replacement : e,
    ],
    removed: {
      ...removedExerciseIds,
      oldId,
    }.where((id) => id != replacement.exercise.id),
  );

  /// El día con [changed] en el lugar del ejercicio con su mismo id (por
  /// ejemplo, con otras series o una nota).
  PlanDay updating(PlanExercise changed) => _copy(
    exercises: [
      for (final e in exercises)
        e.exercise.id == changed.exercise.id ? changed : e,
    ],
    removed: removedExerciseIds,
  );

  PlanDay _copy({
    required Iterable<PlanExercise> exercises,
    required Iterable<String> removed,
  }) => PlanDay(
    weekday: weekday,
    type: type,
    exercises: exercises.toList(),
    removedExerciseIds: removed.toList(),
  );

  factory PlanDay.fromMap(Map<String, dynamic> m) => PlanDay(
    weekday: (m['weekday'] as num?)?.toInt() ?? 1,
    type: PlanDayType.fromName(m['type'] as String?),
    exercises: [
      for (final e in m['exercises'] as List? ?? const [])
        PlanExercise.fromMap(Map<String, dynamic>.from(e)),
    ],
    removedExerciseIds: List<String>.from(
      m['removedExerciseIds'] as List? ?? const [],
    ),
  );

  Map<String, dynamic> toMap() => {
    'weekday': weekday,
    'type': type.name,
    'exercises': [for (final e in exercises) e.toMap()],
    'removedExerciseIds': removedExerciseIds,
  };
}

/// Se guarda entero en `users/{uid}/plan/current`.
class TrainingPlan {
  const TrainingPlan({required this.generatedAt, required this.days});

  final DateTime generatedAt;

  /// Ordenados de lunes a domingo.
  final List<PlanDay> days;

  List<PlanDayType> get structure => [for (final d in days) d.type];

  /// Null si es de descanso.
  PlanDay? dayFor(int weekday) {
    for (final day in days) {
      if (day.weekday == weekday) return day;
    }
    return null;
  }

  TrainingPlan withDay(PlanDay day) => TrainingPlan(
    generatedAt: generatedAt,
    days: [for (final d in days) d.weekday == day.weekday ? day : d],
  );

  factory TrainingPlan.fromMap(Map<String, dynamic> m) => TrainingPlan(
    generatedAt: (m['generatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    days: [
      for (final d in m['days'] as List? ?? const [])
        PlanDay.fromMap(Map<String, dynamic>.from(d)),
    ],
  );

  Map<String, dynamic> toMap() => {
    'generatedAt': Timestamp.fromDate(generatedAt),
    'days': [for (final d in days) d.toMap()],
  };
}
