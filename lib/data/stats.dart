import 'package:flutter/material.dart';

import '../models/models.dart';
import 'app_store.dart';
import 'nutrition_calculator.dart';
import 'routine_generator.dart';
import 'workout_draft.dart';

/// Datos calculados a partir del store. No leen ni escriben en Firestore.
extension AppStoreStats on AppStore {
  DailyMacros macrosFor(DateTime day) {
    final ofDay = nutritionFor(day);
    return DailyMacros(
      kcal: ofDay.fold(0, (s, e) => s + e.kcal),
      protein: ofDay.fold(0, (s, e) => s + e.protein),
      carbs: ofDay.fold(0, (s, e) => s + e.carbs),
      fat: ofDay.fold(0, (s, e) => s + e.fat),
    );
  }

  List<NutritionEntry> nutritionFor(DateTime day) {
    return nutritionLogs
        .where((e) => DateUtils.isSameDay(e.date, day))
        .toList();
  }

  /// Usa [profile] si se indica (como el cuestionario sin guardar), si no el
  /// de la sesión y, sin sesión, uno por defecto.
  DailyMacros macroTargets([UserProfile? profile]) {
    final p = profile ?? user ?? UserProfile(name: '', username: '', email: '');
    return NutritionCalculator.macros(p);
  }

  DateTime get _monday {
    final now = DateTime.now();
    return DateTime(now.year, now.month, now.day - (now.weekday - 1));
  }

  Iterable<Workout> get _thisWeek =>
      workouts.where((w) => !w.date.isBefore(_monday));

  int workoutsThisWeek() => _thisWeek.length;

  bool trainedOn(DateTime day) =>
      workouts.any((w) => DateUtils.isSameDay(w.date, day));

  /// Hasta hoy, o hasta ayer si hoy todavía no ha entrenado.
  int streakDays() {
    final now = DateTime.now();
    var day = DateTime(now.year, now.month, now.day);
    if (!trainedOn(day)) day = day.subtract(const Duration(days: 1));
    var streak = 0;
    while (trainedOn(day)) {
      streak++;
      day = day.subtract(const Duration(days: 1));
    }
    return streak;
  }

  int bestStreak() {
    final days = {
      for (final w in workouts) DateTime(w.date.year, w.date.month, w.date.day),
    }.toList()..sort();
    var best = 0;
    var current = 0;
    DateTime? prev;
    for (final d in days) {
      // Por fecha de calendario, para no fallar con el cambio de hora.
      final next = prev == null
          ? null
          : DateTime(prev.year, prev.month, prev.day + 1);
      current = next != null && DateUtils.isSameDay(d, next) ? current + 1 : 1;
      if (current > best) best = current;
      prev = d;
    }
    return best;
  }

  double totalVolume() => workouts.fold(0, (s, w) => s + w.volumeKg);

  int totalMinutes() => workouts.fold(0, (s, w) => s + w.durationMin);

  int totalSets() => workouts.fold(
    0,
    (s, w) => s + w.exercises.fold(0, (t, e) => t + e.sets.length),
  );

  String? favoriteExercise() {
    final counts = <String, int>{};
    for (final w in workouts) {
      for (final e in w.exercises) {
        counts[e.exercise.name] = (counts[e.exercise.name] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) return null;
    return counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
  }

  int nutritionDaysLogged() => {
    for (final n in nutritionLogs)
      DateTime(n.date.year, n.date.month, n.date.day),
  }.length;

  /// La última es la actual.
  List<int> workoutsPerWeek({int weeks = 8}) {
    final counts = List.filled(weeks, 0);
    for (final w in workouts) {
      final diff = _monday.difference(
        DateTime(w.date.year, w.date.month, w.date.day - (w.date.weekday - 1)),
      );
      final weeksAgo = (diff.inHours / (24 * 7)).round();
      if (weeksAgo >= 0 && weeksAgo < weeks) counts[weeks - 1 - weeksAgo]++;
    }
    return counts;
  }

  Routine? activeRoutine() {
    final all = [...routines, for (final a in assignedToMe) a.routine];
    for (final w in workouts) {
      if (w.routineId == null) continue;
      for (final r in all) {
        if (r.id == w.routineId) return r;
      }
    }
    return null;
  }

  int sessionsThisWeek(String routineId) =>
      _thisWeek.where((w) => w.routineId == routineId).length;

  /// Del entreno más reciente que lo tenga. Son las pistas de los campos
  /// vacíos del entrenamiento en directo.
  List<WorkoutSet> lastSetsOf(String exerciseId) {
    Workout? latest;
    List<WorkoutSet> sets = const [];
    for (final w in workouts) {
      for (final e in w.exercises) {
        if (e.exercise.id != exerciseId) continue;
        if (latest == null || w.date.isAfter(latest.date)) {
          latest = w;
          sets = e.sets;
        }
      }
    }
    return sets;
  }

  /// De la más reciente a la más antigua (como mucho [limit]).
  List<({DateTime date, WorkoutExercise entry})> historyOf(
    String exerciseId, {
    int limit = 10,
  }) {
    final history = [
      for (final w in workouts)
        for (final e in w.exercises)
          if (e.exercise.id == exerciseId) (date: w.date, entry: e),
    ]..sort((a, b) => b.date.compareTo(a.date));
    return history.take(limit).toList();
  }

  /// Mismo patrón, que pueda hacer y no esté en [exclude]. No filtra por
  /// nivel, para que haya más opciones.
  List<Exercise> substituteSuggestions(
    Exercise exercise, {
    Set<String> exclude = const {},
  }) {
    final profile = user;
    if (profile == null || exercise.pattern == MovementPattern.other) {
      return const [];
    }
    return RoutineGenerator.candidates(
      exercise.pattern,
      profile,
      exercises,
      exclude: {...exclude, exercise.id},
      ignoreLevel: true,
    );
  }

  /// Solo las rutinas propias se pueden actualizar al terminar el entreno.
  bool isOwnRoutine(String routineId) =>
      routines.any((r) => r.id == routineId && !r.isTemplate);

  List<Exercise> planSuggestions(PlanDay day) {
    final profile = user;
    if (profile == null) return const [];
    return RoutineGenerator.suggestionsFor(day, profile, exercises);
  }

  /// Hoy o, si no toca, el próximo día de entreno. Null sin plan.
  DayWorkout? nextWorkout(DateTime now) {
    for (var offset = 0; offset < 7; offset++) {
      // Con % 7, después del domingo (7) vuelve el lunes (1).
      final weekday = (now.weekday - 1 + offset) % 7 + 1;
      final workout = workoutFor(weekday);
      if (workout != null) return workout;
    }
    return null;
  }

  /// Null si es día de descanso. Si el entrenador le ha asignado alguna
  /// rutina, va la última en todos los días de entreno (no tienen día).
  DayWorkout? workoutFor(int weekday) {
    final day = plan?.dayFor(weekday);
    if (day == null) return null;
    if (assignedToMe.isNotEmpty) {
      // Ordenada de la más nueva a la más antigua.
      final routine = assignedToMe.first.routine;
      return DayWorkout(
        weekday: weekday,
        name: routine.name,
        routine: routine,
        fromTrainer: true,
      );
    }
    return DayWorkout(
      weekday: weekday,
      name: day.name,
      planDay: day,
      routine: Routine(
        id: 'plan-${day.weekday}',
        name: day.title,
        description: '',
        templateName: 'Mi plan',
        exercises: [for (final e in day.exercises) e.exercise],
      ),
    );
  }

  /// Beber más de este número de veces el objetivo es demasiado.
  static const waterExcessFactor = 2;

  /// "Hoy: entreno hecho", "Hoy: descanso" o "Mar: hora de entrenar".
  String todayStatus(DateTime now) {
    if (trainedOn(now)) return 'Hoy: entreno hecho';
    final currentPlan = plan;
    if (currentPlan != null && currentPlan.dayFor(now.weekday) == null) {
      return 'Hoy: descanso';
    }
    final shortDay = ProfileOptions.weekdayNames[now.weekday - 1].substring(
      0,
      3,
    );
    return '$shortDay: hora de entrenar';
  }

  /// Solo sale al cruzar un límite, no en cada vaso.
  String? waterMessage(int beforeMl, int afterMl) {
    final goal = waterGoalMl;
    final tooMuch = goal * waterExcessFactor;
    if (beforeMl <= tooMuch && afterMl > tooMuch) {
      return 'Estás bebiendo mucha agua, ten cuidado';
    }
    if (beforeMl < goal && afterMl >= goal) {
      return '¡Objetivo de agua cumplido!';
    }
    return null;
  }

  int get waterGoalMl => waterGoalMlFor(user);

  /// 35 ml por kg, redondeado a 100 ml.
  int waterGoalMlFor(UserProfile? profile) {
    final ml = (profile?.weightKg ?? 75) * 35;
    return (ml / 100).round() * 100;
  }
}

/// "Entreno de hoy" en Inicio.
class DayWorkout {
  const DayWorkout({
    required this.weekday,
    required this.name,
    required this.routine,
    this.planDay,
    this.fromTrainer = false,
  });

  final int weekday;
  final String name;
  final Routine routine;

  /// Null si es la rutina del entrenador.
  final PlanDay? planDay;
  final bool fromTrainer;

  /// "Hoy · Martes" o "Jueves".
  String dayLabel(int todayWeekday) {
    final dayName = ProfileOptions.weekdayNames[weekday.clamp(1, 7) - 1];
    return weekday == todayWeekday ? 'Hoy · $dayName' : dayName;
  }

  String get exerciseCountLabel {
    final count = routine.exercises.length;
    return '$count ${count == 1 ? 'ejercicio' : 'ejercicios'}';
  }

  /// Como empezarán en el entrenamiento.
  List<DraftExercise> get plannedExercises {
    final day = planDay;
    if (day != null) {
      return [for (final e in day.exercises) DraftExercise.fromPlan(e)];
    }
    return [for (final e in routine.exercises) DraftExercise.basic(e)];
  }
}

/// 250 → "0,25"; 500 → "0,5"; 1000 → "1".
String formatLiters(int ml) {
  final fixed = (ml / 1000).toStringAsFixed(2); // 500 → "0.50"
  final trimmed = fixed.replaceFirst(RegExp(r'\.?0+$'), '');
  return trimmed.replaceAll('.', ',');
}
