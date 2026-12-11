part of 'models.dart';

// Entrenos hechos, rutinas y rutinas asignadas por un entrenador
// (`users/{uid}/workouts`, `users/{uid}/routines` y `assignedRoutines`).

class WorkoutSet {
  const WorkoutSet({required this.reps, required this.weightKg});

  final int reps;
  final double weightKg;

  factory WorkoutSet.fromMap(Map<String, dynamic> m) => WorkoutSet(
    reps: (m['reps'] as num).toInt(),
    weightKg: (m['weightKg'] as num).toDouble(),
  );

  Map<String, dynamic> toMap() => {'reps': reps, 'weightKg': weightKg};
}

class WorkoutExercise {
  const WorkoutExercise({
    required this.exercise,
    required this.sets,
    this.comment,
  });

  final Exercise exercise;
  final List<WorkoutSet> sets;

  /// Lo ve también su entrenador.
  final String? comment;

  factory WorkoutExercise.fromMap(Map<String, dynamic> m) => WorkoutExercise(
    exercise: Exercise.fromMap(Map<String, dynamic>.from(m['exercise'])),
    sets: [
      for (final s in m['sets'] as List)
        WorkoutSet.fromMap(Map<String, dynamic>.from(s)),
    ],
    comment: m['comment'] as String?,
  );

  Map<String, dynamic> toMap() => {
    'exercise': exercise.toMap(),
    'sets': [for (final s in sets) s.toMap()],
    'comment': ?comment,
  };
}

class Workout {
  static const minutesPerExercise = 5;

  const Workout({
    required this.id,
    required this.name,
    required this.date,
    required this.durationMin,
    required this.exercises,
    this.routineId,
    this.scheduledFor,
  });

  final String id;
  final String name;

  /// Cuándo se hizo de verdad. Es la que cuenta para la racha y las
  /// estadísticas.
  final DateTime date;
  final int durationMin;
  final List<WorkoutExercise> exercises;

  final String? routineId;

  /// Si se adelantó el entreno de un día futuro del plan, ese día (por
  /// ejemplo, el jueves). Null en los demás casos. Los entrenos antiguos no
  /// lo tienen.
  final DateTime? scheduledFor;

  /// Día del plan que este entreno deja como completado: el día al que se
  /// adelantó o, si no, el día en que se hizo.
  DateTime get planDay => scheduledFor ?? date;

  double get volumeKg => exercises.fold(
    0,
    (total, ex) =>
        total + ex.sets.fold(0, (s, set) => s + set.reps * set.weightKg),
  );

  factory Workout.fromMap(String id, Map<String, dynamic> m) => Workout(
    id: id,
    routineId: m['routineId'] as String?,
    name: m['name'] as String,
    date: (m['date'] as Timestamp).toDate(),
    durationMin: (m['durationMin'] as num).toInt(),
    exercises: [
      for (final e in m['exercises'] as List)
        WorkoutExercise.fromMap(Map<String, dynamic>.from(e)),
    ],
    scheduledFor: (m['scheduledFor'] as Timestamp?)?.toDate(),
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'date': Timestamp.fromDate(date),
    'durationMin': durationMin,
    'exercises': [for (final e in exercises) e.toMap()],
    'routineId': ?routineId,
    // Como `routineId`: solo se guarda si lo hay.
    if (scheduledFor case final day?) 'scheduledFor': Timestamp.fromDate(day),
  };
}

class Routine {
  const Routine({
    required this.id,
    required this.name,
    required this.description,
    required this.templateName,
    required this.exercises,
    this.isTemplate = false,
    this.recommendedDays,
  });

  final String id;
  final String name;
  final String description;
  final String templateName;
  final List<Exercise> exercises;
  final bool isTemplate;

  /// Solo plantillas.
  final int? recommendedDays;

  static const levels = ['Principiante', 'Intermedio', 'Avanzado'];

  /// El del ejercicio más exigente.
  String get level {
    var max = 0;
    for (final e in exercises) {
      final i = levels.indexOf(e.level);
      if (i > max) max = i;
    }
    return levels[max];
  }

  List<String> get muscleGroups =>
      {for (final e in exercises) e.muscleGroup}.toList();

  int get estimatedMin => exercises.length * Workout.minutesPerExercise;

  factory Routine.fromMap(
    String id,
    Map<String, dynamic> m, {
    bool isTemplate = false,
  }) => Routine(
    id: id,
    name: m['name'] as String,
    description: m['description'] as String? ?? '',
    templateName: m['templateName'] as String? ?? 'Personal',
    isTemplate: isTemplate,
    recommendedDays: (m['recommendedDays'] as num?)?.toInt(),
    exercises: [
      for (final e in m['exercises'] as List)
        Exercise.fromMap(Map<String, dynamic>.from(e)),
    ],
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'description': description,
    'templateName': templateName,
    'exercises': [for (final e in exercises) e.toMap()],
    'recommendedDays': ?recommendedDays,
    'createdAt': Timestamp.now(),
  };
}

/// Va en `assignedRoutines` para que la lean el entrenador y el usuario.
class AssignedRoutine {
  const AssignedRoutine({
    required this.id,
    required this.routine,
    required this.trainerId,
    required this.trainerName,
    required this.userId,
    required this.userName,
    required this.createdAt,
    this.dayNumber,
  });

  final String id;
  final Routine routine;
  final String trainerId;
  final String trainerName;
  final String userId;
  final String userName;
  final DateTime createdAt;

  /// Día del plan del cliente en el que va la rutina, por orden: 1 = su
  /// primer día de entreno de la semana, 2 = el segundo… Se guarda el orden
  /// y no el día de la semana para que siga valiendo si el cliente cambia
  /// qué días entrena. Null en las asignaciones antiguas, que iban en todos
  /// los días de entreno.
  final int? dayNumber;

  /// "Día 2", o "Todos los días" en las asignaciones antiguas.
  String get dayLabel =>
      dayNumber == null ? 'Todos los días' : 'Día $dayNumber';

  factory AssignedRoutine.fromMap(String id, Map<String, dynamic> m) {
    final routine = Routine.fromMap(id, m);
    return AssignedRoutine(
      id: id,
      routine: Routine(
        id: id,
        name: routine.name,
        description: routine.description,
        templateName: 'Entrenador',
        exercises: routine.exercises,
      ),
      trainerId: m['trainerId'] as String,
      trainerName: m['trainerName'] as String? ?? 'Entrenador',
      userId: m['userId'] as String,
      userName: m['userName'] as String? ?? '',
      createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      dayNumber: (m['dayNumber'] as num?)?.toInt(),
    );
  }

  Map<String, dynamic> toMap() => {
    ...routine.toMap(),
    'trainerId': trainerId,
    'trainerName': trainerName,
    'userId': userId,
    'userName': userName,
    'createdAt': Timestamp.fromDate(createdAt),
    'dayNumber': ?dayNumber,
  };
}
