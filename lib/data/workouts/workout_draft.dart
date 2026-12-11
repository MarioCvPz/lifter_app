import '../../models/models.dart';
import 'routine_generator.dart';

// Borrador del entrenamiento en directo, en Dart puro para poder probarlo
// sin Flutter. Al terminar se convierte en un [Workout].

/// [weightKg] y [reps] son null mientras el campo está vacío.
class DraftSet {
  DraftSet({this.weightKg, this.reps, this.done = false});

  double? weightKg;
  int? reps;

  /// Marcada con ✓. Solo se guardan estas (al terminar, las que tienen
  /// algo escrito se marcan solas: ver [DraftExercise.markTypedSets]).
  bool done;

  /// Un peso vacío cuenta como 0 kg (peso corporal).
  double get liftedKg => (reps ?? 0) * (weightKg ?? 0);
}

class DraftExercise {
  DraftExercise({
    required this.exercise,
    required this.targetSets,
    this.minReps,
    this.maxReps,
    this.restSeconds = defaultRestSeconds,
    this.originalId,
    this.trainerNote,
  }) : sets = [for (var i = 0; i < targetSets; i++) DraftSet()];

  /// Con el objetivo que marca el plan (y la nota del entrenador, si hay).
  factory DraftExercise.fromPlan(PlanExercise planned) => DraftExercise(
    exercise: planned.exercise,
    targetSets: planned.sets,
    minReps: planned.minReps,
    maxReps: planned.maxReps,
    restSeconds: planned.restSeconds,
    originalId: planned.exercise.id,
    trainerNote: planned.trainerNote,
  );

  /// 3 series, sin objetivo de reps y 90 s.
  factory DraftExercise.basic(Exercise exercise, {String? originalId}) =>
      DraftExercise(
        exercise: exercise,
        targetSets: defaultSets,
        originalId: originalId,
      );

  static const defaultSets = 3;
  static const defaultRestSeconds = 90;

  final Exercise exercise;
  final int targetSets;

  /// Null si no hay objetivo.
  final int? minReps;
  final int? maxReps;
  final int restSeconds;

  /// Id del ejercicio del plan o la rutina que ocupa este hueco, o null si
  /// se ha añadido hoy. Sirve para saber qué ha cambiado.
  final String? originalId;

  /// Nota que dejó el entrenador en este ejercicio del plan, o null.
  final String? trainerNote;

  /// Comentario de hoy ("Molestia en el hombro…"). Vacío si no hay.
  String comment = '';

  final List<DraftSet> sets;

  static const maxRepsPerSet = 100;
  static const maxWeightKg = 500.0;

  int get doneSets => sets.where((s) => s.done).length;

  /// Solo las series marcadas.
  double get liftedKg =>
      sets.where((s) => s.done).fold(0, (total, s) => total + s.liftedKg);

  String get setsLabel => '$targetSets ${targetSets == 1 ? 'serie' : 'series'}';

  String? get repsLabel {
    final min = minReps;
    final max = maxReps;
    if (min == null || max == null) return null;
    return min == max ? '$min reps' : '$min–$max reps';
  }

  String get restLabel => 'Descanso ${formatRest(restSeconds)}';

  /// "4 × 8–12 · 1:30", o "3 series · 1:30" sin objetivo de repeticiones.
  String get previewLabel {
    final min = minReps;
    final max = maxReps;
    final rest = formatRest(restSeconds);
    if (min == null || max == null) return '$setsLabel · $rest';
    final reps = min == max ? '$min' : '$min–$max';
    return '$targetSets × $reps · $rest';
  }

  void addSet() => sets.add(DraftSet());

  /// Si se queda sin series, el ejercicio no se guardará.
  void removeSet(int index) => sets.removeAt(index);

  /// La misma serie de la última vez o, si hoy hace más, la última que
  /// hizo. Null si nunca ha hecho el ejercicio.
  static WorkoutSet? hintFor(List<WorkoutSet> lastSets, int index) {
    if (lastSets.isEmpty) return null;
    return index < lastSets.length ? lastSets[index] : lastSets.last;
  }

  /// Al marcarla, los campos vacíos se rellenan con [hint]. Devuelve el
  /// error si la serie no es válida (y no se marca).
  String? toggleSet(int index, WorkoutSet? hint) {
    final set = sets[index];
    if (set.done) {
      set.done = false;
      return null;
    }
    final reps = set.reps ?? hint?.reps;
    final weight = set.weightKg ?? hint?.weightKg ?? 0;
    final error = validateSet(reps, weight);
    if (error != null) return error;
    set
      ..reps = reps
      ..weightKg = weight
      ..done = true;
    return null;
  }

  /// Devuelve el primer error; las demás sí quedan marcadas.
  String? markAll(List<WorkoutSet> lastSets) {
    String? firstError;
    for (var i = 0; i < sets.length; i++) {
      if (sets[i].done) continue;
      final error = toggleSet(i, hintFor(lastSets, i));
      firstError ??= error;
    }
    return firstError;
  }

  /// Al terminar el entreno: marca las series en las que el usuario escribió
  /// algo (reps o kg) pero se le olvidó pulsar ✓. Los campos vacíos se
  /// rellenan con [lastSets], igual que al marcar. Las series vacías del
  /// todo no se tocan (no se sabe si las hizo). Devuelve el primer error.
  String? markTypedSets(List<WorkoutSet> lastSets) {
    String? firstError;
    for (var i = 0; i < sets.length; i++) {
      final set = sets[i];
      if (set.done || (set.reps == null && set.weightKg == null)) continue;
      firstError ??= toggleSet(i, hintFor(lastSets, i));
    }
    return firstError;
  }

  static String? validateSet(int? reps, double weightKg) {
    if (reps == null || reps <= 0) {
      return 'Escribe las repeticiones de la serie (más de 0).';
    }
    if (reps > maxRepsPerSet) {
      return 'Como máximo $maxRepsPerSet repeticiones por serie.';
    }
    if (weightKg < 0 || weightKg > maxWeightKg) {
      return 'El peso tiene que estar entre 0 y ${formatKg(maxWeightKg)} kg.';
    }
    return null;
  }
}

class WorkoutDraft {
  WorkoutDraft({
    required this.name,
    required this.startedAt,
    this.planDay,
    this.routine,
    List<DraftExercise>? exercises,
  }) : exercises = exercises ?? [];

  factory WorkoutDraft.fromPlanDay(PlanDay day, DateTime startedAt) =>
      WorkoutDraft(
        name: day.name,
        startedAt: startedAt,
        planDay: day,
        exercises: [for (final e in day.exercises) DraftExercise.fromPlan(e)],
      );

  factory WorkoutDraft.fromRoutine(Routine routine, DateTime startedAt) =>
      WorkoutDraft(
        name: routine.name,
        startedAt: startedAt,
        routine: routine,
        exercises: [
          for (final e in routine.exercises)
            DraftExercise.basic(e, originalId: e.id),
        ],
      );

  factory WorkoutDraft.empty(DateTime startedAt) =>
      WorkoutDraft(name: 'Entrenamiento', startedAt: startedAt);

  final String name;

  /// El cronómetro es ahora − [startedAt], así no se desajusta aunque el
  /// Timer se retrase.
  final DateTime startedAt;

  final PlanDay? planDay;

  final Routine? routine;

  final List<DraftExercise> exercises;

  int get totalSets => exercises.fold(0, (t, e) => t + e.sets.length);

  int get doneSets => exercises.fold(0, (t, e) => t + e.doneSets);

  double get liftedKg => exercises.fold(0, (t, e) => t + e.liftedKg);

  String get summary =>
      '$doneSets de $totalSets series · ${formatKg(liftedKg)} kg levantados';

  /// Nunca negativo, por si el reloj del móvil se atrasa.
  Duration elapsed(DateTime now) {
    final time = now.difference(startedAt);
    return time.isNegative ? Duration.zero : time;
  }

  /// 10 horas.
  static const maxDurationMin = 600;

  /// Fecha con la que se guarda el entreno al terminarlo. Normalmente
  /// [now]. Si se está completando un día pasado ([day]), ese día con la
  /// hora de ahora: así cuenta para ese día y no para hoy. Si se adelanta
  /// el entreno de un día futuro, se guarda con [now], porque se hace hoy.
  static DateTime savedDate(DateTime? day, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    if (day == null || !day.isBefore(today)) return now;
    return DateTime(day.year, day.month, day.day, now.hour, now.minute);
  }

  /// Día del plan al que corresponde el entreno si se adelanta el de un día
  /// futuro ([day]); null si es de hoy o de un día pasado. Ese día sale como
  /// completado aunque el entreno se guarde con la fecha de hoy.
  static DateTime? scheduledFor(DateTime? day, DateTime now) {
    final today = DateTime(now.year, now.month, now.day);
    if (day == null || !day.isAfter(today)) return null;
    return DateTime(day.year, day.month, day.day);
  }

  /// Como mínimo 1 y como mucho [maxDurationMin] (por si se deja la
  /// pantalla abierta).
  int durationMin(DateTime now) {
    final minutes = (elapsed(now).inSeconds / 60).round();
    return minutes.clamp(1, maxDurationMin);
  }

  int get doneExercises => exercises.where((e) => e.doneSets > 0).length;

  // --- Cambios de ejercicios ---

  Set<String> get exerciseIds => {for (final e in exercises) e.exercise.id};

  Set<String> get _originalIds {
    final day = planDay;
    if (day != null) return {for (final e in day.exercises) e.exercise.id};
    return {for (final e in routine?.exercises ?? const <Exercise>[]) e.id};
  }

  /// Cambiar el orden no cuenta: solo vale para hoy.
  bool get hasChanges {
    final now = exerciseIds;
    final before = _originalIds;
    return now.length != before.length || !now.containsAll(before);
  }

  void insert(Exercise exercise, {int? index}) => exercises.insert(
    index ?? exercises.length,
    DraftExercise.basic(exercise),
  );

  /// Mantiene el objetivo y el hueco del plan; las series empiezan vacías.
  void replaceAt(int index, Exercise replacement) {
    final old = exercises[index];
    exercises[index] = DraftExercise(
      exercise: replacement,
      targetSets: old.targetSets,
      minReps: old.minReps,
      maxReps: old.maxReps,
      restSeconds: old.restSeconds,
      originalId: old.originalId,
    );
  }

  void move(int index, int delta) {
    final target = index + delta;
    if (target < 0 || target >= exercises.length) return;
    final item = exercises.removeAt(index);
    exercises.insert(target, item);
  }

  void removeAt(int index) => exercises.removeAt(index);

  /// [day] con los ejercicios quitados, sustituidos y añadidos hoy. Los
  /// nuevos quedan como `isCustom`.
  PlanDay applyToPlanDay(PlanDay day, UserProfile profile) {
    PlanExercise custom(Exercise e) =>
        RoutineGenerator.prescribe(e, profile, isCustom: true);
    final kept = {
      for (final e in exercises)
        if (e.originalId != null) e.originalId,
    };
    var result = day;
    for (final planned in day.exercises) {
      if (!kept.contains(planned.exercise.id)) {
        result = result.withoutExercise(planned.exercise.id);
      }
    }
    for (final item in exercises) {
      final originalId = item.originalId;
      if (originalId == null) {
        if (!result.contains(item.exercise.id)) {
          result = result.withExercise(custom(item.exercise));
        }
      } else if (originalId != item.exercise.id) {
        result = result.replacing(originalId, custom(item.exercise));
      }
    }
    return result;
  }

  Routine applyToRoutine(Routine original) => Routine(
    id: original.id,
    name: original.name,
    description: original.description,
    templateName: original.templateName,
    exercises: [for (final e in exercises) e.exercise],
  );

  /// Error que impide guardar: no hay series marcadas o alguna marcada se
  /// ha cambiado después a un valor no válido.
  String? finishError() {
    if (doneSets == 0) {
      return 'Marca al menos una serie para guardar el entrenamiento.';
    }
    for (final item in exercises) {
      for (final set in item.sets.where((s) => s.done)) {
        final error = DraftExercise.validateSet(set.reps, set.weightKg ?? 0);
        if (error != null) return '${item.exercise.name}: $error';
      }
    }
    return null;
  }

  /// Solo las series marcadas. Llamar después de [finishError].
  Workout toWorkout({
    required String id,
    required DateTime date,
    required int durationMin,
    DateTime? scheduledFor,
  }) => Workout(
    id: id,
    name: name,
    date: date,
    durationMin: durationMin,
    routineId: routine?.id,
    scheduledFor: scheduledFor,
    exercises: [
      for (final item in exercises)
        if (item.doneSets > 0)
          WorkoutExercise(
            exercise: item.exercise,
            sets: [
              for (final set in item.sets)
                if (set.done)
                  // finishError ya ha comprobado que reps no es null.
                  WorkoutSet(reps: set.reps ?? 0, weightKg: set.weightKg ?? 0),
            ],
            comment: item.comment.trim().isEmpty ? null : item.comment.trim(),
          ),
    ],
  );
}

/// "05:07", o "1:05:07" si pasa de una hora.
String formatClock(Duration time) {
  String twoDigits(int n) => n.toString().padLeft(2, '0');
  final minutes = twoDigits(time.inMinutes % 60);
  final seconds = twoDigits(time.inSeconds % 60);
  if (time.inHours > 0) return '${time.inHours}:$minutes:$seconds';
  return '$minutes:$seconds';
}

/// "1:30".
String formatRest(int seconds) {
  final rest = (seconds % 60).toString().padLeft(2, '0');
  return '${seconds ~/ 60}:$rest';
}

/// 60 → "60"; 62.5 → "62,5".
String formatKg(double kg) {
  if (kg == kg.roundToDouble()) return kg.toStringAsFixed(0);
  return kg.toStringAsFixed(1).replaceAll('.', ',');
}

/// Guarda cuándo termina y calcula lo que falta con la hora actual, así
/// no se desajusta.
class RestCountdown {
  static const options = [30, 60, 90, 120, 150, 180];

  static const step = 15;

  /// Null si no hay descanso en marcha.
  DateTime? endsAt;

  int totalSeconds = 0;

  bool get isRunning => endsAt != null;

  void start(int seconds, DateTime now) {
    totalSeconds = seconds;
    endsAt = now.add(Duration(seconds: seconds));
  }

  /// Si al restar ya no queda nada, el descanso termina.
  void add(int seconds, DateTime now) {
    final end = endsAt;
    if (end == null) return;
    final next = end.add(Duration(seconds: seconds));
    if (!next.isAfter(now)) {
      skip();
      return;
    }
    endsAt = next;
    totalSeconds = (totalSeconds + seconds).clamp(1, 24 * 60 * 60);
  }

  void skip() => endsAt = null;

  /// Redondea hacia arriba: con 0,4 s queda "0:01".
  int remainingSeconds(DateTime now) {
    final end = endsAt;
    if (end == null) return 0;
    final millis = end.difference(now).inMilliseconds;
    return millis <= 0 ? 0 : (millis / 1000).ceil();
  }

  /// Devuelve true una sola vez, para vibrar al terminar.
  bool finishIfDue(DateTime now) {
    final end = endsAt;
    if (end == null || end.isAfter(now)) return false;
    skip();
    return true;
  }
}
