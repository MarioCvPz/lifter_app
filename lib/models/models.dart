import 'package:cloud_firestore/cloud_firestore.dart';

/// En Firestore y en el JSON se guarda [key].
enum MovementPattern {
  horizontalPush('empuje_horizontal', 'Empuje horizontal'),
  verticalPush('empuje_vertical', 'Empuje vertical'),
  horizontalPull('tiron_horizontal', 'Tirón horizontal'),
  verticalPull('tiron_vertical', 'Tirón vertical'),
  squat('sentadilla', 'Sentadilla'),
  hinge('bisagra', 'Bisagra de cadera'),
  unilateral('unilateral', 'Unilateral'),
  glute('gluteo', 'Glúteo'),
  chestIsolation('pecho_aislamiento', 'Pecho (aislamiento)'),
  lateralDelt('hombro_lateral', 'Hombro lateral'),
  rearDelt('hombro_posterior', 'Hombro posterior'),
  biceps('biceps', 'Bíceps'),
  triceps('triceps', 'Tríceps'),
  quadIsolation('cuadriceps_aislamiento', 'Cuádriceps (aislamiento)'),
  hamstringIsolation('femoral_aislamiento', 'Femoral (aislamiento)'),
  calf('gemelo', 'Gemelo'),
  core('core', 'Core'),

  /// Para las copias antiguas de ejercicios, que no tienen patrón.
  other('otro', 'Otro');

  const MovementPattern(this.key, this.label);
  final String key;
  final String label;

  static MovementPattern fromName(String? name) {
    return MovementPattern.values.firstWhere(
      (p) => p.key == name || p.name == name,
      orElse: () => MovementPattern.other,
    );
  }
}

class Exercise {
  const Exercise({
    required this.id,
    required this.name,
    required this.muscleGroup,
    required this.equipment,
    required this.level,
    this.pattern = MovementPattern.other,
    this.isCompound = false,
    this.stressedZones = const [],
  });

  static const compoundType = 'multiarticular';
  static const isolationType = 'aislamiento';

  final String id;
  final String name;
  final String muscleGroup;
  final String equipment;
  final String level;
  final MovementPattern pattern;

  /// False si es de aislamiento.
  final bool isCompound;

  /// Con los nombres de [ProfileOptions.injuries].
  final List<String> stressedZones;

  /// Las copias antiguas no tienen `pattern`, `type` ni `stressedZones`.
  factory Exercise.fromMap(Map<String, dynamic> m) => Exercise(
    id: m['id'] as String,
    name: m['name'] as String,
    muscleGroup: m['muscleGroup'] as String,
    equipment: m['equipment'] as String,
    level: m['level'] as String,
    pattern: MovementPattern.fromName(m['pattern'] as String?),
    isCompound: m['type'] == compoundType,
    stressedZones: [
      for (final zone in m['stressedZones'] as List? ?? const [])
        ProfileOptions.injuryNamed(zone as String),
    ],
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'muscleGroup': muscleGroup,
    'equipment': equipment,
    'level': level,
    'pattern': pattern.key,
    'type': isCompound ? compoundType : isolationType,
    'stressedZones': stressedZones,
  };

  // Se recrean en cada lectura de Firestore, así que se comparan por id.
  @override
  bool operator ==(Object other) => other is Exercise && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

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
  });

  final String id;
  final String name;
  final DateTime date;
  final int durationMin;
  final List<WorkoutExercise> exercises;

  final String? routineId;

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
  );

  Map<String, dynamic> toMap() => {
    'name': name,
    'date': Timestamp.fromDate(date),
    'durationMin': durationMin,
    'exercises': [for (final e in exercises) e.toMap()],
    'routineId': ?routineId,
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

class Food {
  const Food({
    required this.id,
    required this.name,
    required this.kcalPer100,
    required this.proteinPer100,
    required this.carbsPer100,
    required this.fatPer100,
  });

  final String id;
  final String name;
  final double kcalPer100;
  final double proteinPer100;
  final double carbsPer100;
  final double fatPer100;

  factory Food.fromMap(Map<String, dynamic> m) => Food(
    id: m['id'] as String,
    name: m['name'] as String,
    kcalPer100: (m['kcalPer100'] as num).toDouble(),
    proteinPer100: (m['proteinPer100'] as num).toDouble(),
    carbsPer100: (m['carbsPer100'] as num).toDouble(),
    fatPer100: (m['fatPer100'] as num).toDouble(),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'kcalPer100': kcalPer100,
    'proteinPer100': proteinPer100,
    'carbsPer100': carbsPer100,
    'fatPer100': fatPer100,
  };
}

class NutritionEntry {
  const NutritionEntry({
    required this.id,
    required this.food,
    required this.grams,
    required this.date,
  });

  final String id;
  final Food food;
  final double grams;
  final DateTime date;

  factory NutritionEntry.fromMap(String id, Map<String, dynamic> m) =>
      NutritionEntry(
        id: id,
        food: Food.fromMap(Map<String, dynamic>.from(m['food'])),
        grams: (m['grams'] as num).toDouble(),
        date: (m['date'] as Timestamp).toDate(),
      );

  Map<String, dynamic> toMap() => {
    'food': food.toMap(),
    'grams': grams,
    'date': Timestamp.fromDate(date),
  };

  double get kcal => food.kcalPer100 * grams / 100;
  double get protein => food.proteinPer100 * grams / 100;
  double get carbs => food.carbsPer100 * grams / 100;
  double get fat => food.fatPer100 * grams / 100;
}

enum UserRole {
  user('Usuario'),
  trainer('Entrenador'),
  admin('Admin');

  const UserRole(this.label);
  final String label;

  /// Los que un admin puede dar. El de admin no se da desde la app: solo lo
  /// tienen las cuentas que ya lo tenían (o se pone en la consola de Firebase).
  static const assignable = [user, trainer];

  static UserRole fromName(String? name) {
    return UserRole.values.firstWhere(
      (r) => r.name == name,
      orElse: () => UserRole.user,
    );
  }
}

class ProfileOptions {
  /// Solo dos porque la fórmula de calorías depende del sexo.
  static const sexes = ['Hombre', 'Mujer'];

  static const experienceDescriptions = [
    'Menos de 6 meses entrenando',
    'De 6 meses a 2 años',
    'Más de 2 años',
  ];
  static const minTrainingDays = 2;
  static const maxTrainingDays = 6;
  static const trainingDays = [1, 2, 3, 4, 5, 6, 7];
  static const weekdayLabels = ['L', 'M', 'X', 'J', 'V', 'S', 'D'];
  static const weekdayNames = [
    'Lunes',
    'Martes',
    'Miércoles',
    'Jueves',
    'Viernes',
    'Sábado',
    'Domingo',
  ];
  static const sessionMinutes = [45, 60, 90];

  static String sessionLabel(int minutes) =>
      minutes == sessionMinutes.last ? '$minutes min o más' : '$minutes min';

  /// Los perfiles antiguos con 30 min (ya no es opción) pasan a 45.
  static int sessionMinutesFrom(int minutes) =>
      minutes < sessionMinutes.first ? sessionMinutes.first : minutes;
  static const equipment = [
    'Barra',
    'Mancuernas',
    'Máquinas',
    'Polea',
    'Peso corporal',
    'Bandas elásticas',
    'Barra de dominadas',
  ];
  static const injuries = [
    'Hombro',
    'Codo',
    'Muñeca',
    'Cuello',
    'Espalda baja',
    'Cadera',
    'Rodilla',
    'Tobillo',
  ];

  /// El JSON trae las zonas en minúscula y el cuestionario con mayúscula:
  /// así se pueden comparar.
  static String injuryNamed(String zone) {
    return injuries.firstWhere(
      (injury) => injury.toLowerCase() == zone.toLowerCase(),
      orElse: () => zone,
    );
  }
}

/// Sin contar los entrenamientos.
enum ActivityLevel {
  sedentary('Sedentario', 'Trabajo sentado y me muevo poco', 1.3),
  lightlyActive('Ligeramente activo', 'Camino algo durante el día', 1.4),
  active('Activo', 'Paso bastante tiempo de pie o caminando', 1.5),
  veryActive('Muy activo', 'Hago trabajo físico o me muevo mucho', 1.6);

  const ActivityLevel(this.label, this.description, this.activityFactor);
  final String label;
  final String description;

  /// Multiplica el metabolismo basal. Ya tiene en cuenta que entrena.
  final double activityFactor;

  static ActivityLevel fromName(String? name) {
    return ActivityLevel.values.firstWhere(
      (level) => level.name == name,
      orElse: () => ActivityLevel.sedentary,
    );
  }
}

enum TrainingGoal {
  muscleGain('Ganar masa muscular', 250),
  fatLoss('Perder grasa', -350),
  bodyRecomposition('Recomposición corporal', -150),
  strength('Ganar fuerza', 150),
  generalHealth('Salud general', 0);

  const TrainingGoal(this.label, this.calorieAdjustment);
  final String label;

  /// Kcal que se suman o restan a las de mantenimiento.
  final int calorieAdjustment;

  /// Acepta también textos de perfiles antiguos.
  static TrainingGoal fromName(String? name) {
    return switch (name) {
      'Hipertrofia' => TrainingGoal.muscleGain,
      'Pérdida de grasa' => TrainingGoal.fatLoss,
      'Fuerza' => TrainingGoal.strength,
      'Salud general' => TrainingGoal.generalHealth,
      _ => TrainingGoal.values.firstWhere(
        (goal) => goal.name == name || goal.label == name,
        orElse: () => TrainingGoal.generalHealth,
      ),
    };
  }
}

enum TrainingPlace {
  gym('Gimnasio', ProfileOptions.equipment),
  home('Casa', ['Mancuernas', 'Bandas elásticas', 'Peso corporal']),
  outdoors('Al aire libre', ['Peso corporal', 'Bandas elásticas']);

  const TrainingPlace(this.label, this.defaultEquipment);
  final String label;
  final List<String> defaultEquipment;

  static TrainingPlace fromName(String? name) {
    return TrainingPlace.values.firstWhere(
      (place) => place.name == name,
      orElse: () => TrainingPlace.gym,
    );
  }
}

class UserProfile {
  UserProfile({
    required this.name,
    required this.username,
    required this.email,
    this.role = UserRole.user,
    this.sex = 'Hombre',
    this.heightCm = 178,
    this.weightKg = 78,
    this.experience = 'Intermedio',
    this.goal = TrainingGoal.muscleGain,
    this.daysPerWeek = 4,
    this.equipment = ProfileOptions.equipment,
    this.surname = '',
    this.birthDate,
    this.activityLevel = ActivityLevel.sedentary,
    this.trainingDays = const [1, 2, 3, 4],
    this.sessionMinutes = 60,
    this.trainingPlace = TrainingPlace.gym,
    this.injuries = const [],
    this.onboardingCompleted = false,
  });

  String name;
  String username;
  String email;
  String surname;

  /// Lo cambia un admin, por eso no va en [toMap].
  final UserRole role;
  String sex;

  /// 0 en una cuenta nueva hasta completar el cuestionario.
  double heightCm;
  double weightKg;
  String experience;
  TrainingGoal goal;
  int daysPerWeek;
  List<String> equipment;
  DateTime? birthDate;
  ActivityLevel activityLevel;
  List<int> trainingDays;
  int sessionMinutes;
  TrainingPlace trainingPlace;
  List<String> injuries;
  bool onboardingCompleted;

  int? get age {
    final date = birthDate;
    if (date == null) return null;

    final today = DateTime.now();
    var years = today.year - date.year;
    if (today.month < date.month ||
        (today.month == date.month && today.day < date.day)) {
      years--;
    }
    return years;
  }

  /// Copia para editar en un formulario. El rol se añade a mano porque
  /// toMap no lo lleva.
  UserProfile copy() => UserProfile.fromMap({...toMap(), 'role': role.name});

  /// Mismos datos de los que depende el plan. Si alguno cambia, hay que
  /// actualizarlo.
  bool sameTrainingAs(UserProfile other) =>
      _sameItems(trainingDays, other.trainingDays) &&
      sessionMinutes == other.sessionMinutes &&
      _sameItems(equipment, other.equipment) &&
      _sameItems(injuries, other.injuries) &&
      goal == other.goal &&
      experience == other.experience;

  /// Sin importar el orden.
  static bool _sameItems<T>(List<T> a, List<T> b) =>
      a.toSet().length == b.toSet().length && a.toSet().containsAll(b);

  factory UserProfile.fromMap(Map<String, dynamic> m) => UserProfile(
    name: m['name'] as String? ?? '',
    username: m['username'] as String? ?? '',
    email: m['email'] as String? ?? '',
    role: UserRole.fromName(m['role'] as String?),
    sex: m['sex'] == 'Mujer' ? 'Mujer' : 'Hombre',
    heightCm: (m['heightCm'] as num?)?.toDouble() ?? 178,
    weightKg: (m['weightKg'] as num?)?.toDouble() ?? 78,
    experience: m['experience'] as String? ?? 'Intermedio',
    goal: TrainingGoal.fromName(m['goal'] as String?),
    daysPerWeek: (m['daysPerWeek'] as num?)?.toInt() ?? 4,
    // Se ignora el material que ya no es una opción (como "Kettlebell").
    equipment: [
      for (final item in m['equipment'] as List? ?? ProfileOptions.equipment)
        if (ProfileOptions.equipment.contains(item)) item as String,
    ],
    surname: m['surname'] as String? ?? '',
    birthDate: (m['birthDate'] as Timestamp?)?.toDate(),
    activityLevel: ActivityLevel.fromName(m['activityLevel'] as String?),
    trainingDays: [
      for (final day in m['trainingDays'] as List? ?? const [1, 2, 3, 4])
        (day as num).toInt(),
    ],
    sessionMinutes: ProfileOptions.sessionMinutesFrom(
      (m['sessionMinutes'] as num?)?.toInt() ?? 60,
    ),
    trainingPlace: TrainingPlace.fromName(m['trainingPlace'] as String?),
    injuries: List<String>.from(m['injuries'] as List? ?? const []),
    onboardingCompleted: m['onboardingCompleted'] as bool? ?? false,
  );

  Map<String, dynamic> toMap() {
    final date = birthDate;
    return {
      'name': name,
      'username': username,
      'email': email,
      'surname': surname,
      'sex': sex,
      'heightCm': heightCm,
      'weightKg': weightKg,
      'experience': experience,
      'goal': goal.name,
      'daysPerWeek': daysPerWeek,
      'equipment': equipment,
      'birthDate': date == null ? null : Timestamp.fromDate(date),
      'activityLevel': activityLevel.name,
      'trainingDays': trainingDays,
      'sessionMinutes': sessionMinutes,
      'trainingPlace': trainingPlace.name,
      'injuries': injuries,
      'onboardingCompleted': onboardingCompleted,
    };
  }
}

class AppUser {
  const AppUser({required this.uid, required this.profile});

  final String uid;
  final UserProfile profile;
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
  });

  final String id;
  final Routine routine;
  final String trainerId;
  final String trainerName;
  final String userId;
  final String userName;
  final DateTime createdAt;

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
    );
  }

  Map<String, dynamic> toMap() => {
    ...routine.toMap(),
    'trainerId': trainerId,
    'trainerName': trainerName,
    'userId': userId,
    'userName': userName,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

class DailyMacros {
  const DailyMacros({
    required this.kcal,
    required this.protein,
    required this.carbs,
    required this.fat,
  });

  final double kcal;
  final double protein;
  final double carbs;
  final double fat;
}

// --- Plan de entrenamiento ---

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
  });

  /// Copia, como en los entrenos: si el admin cambia o borra el ejercicio,
  /// el plan se sigue viendo bien.
  final Exercise exercise;
  final int sets;
  final int minReps;
  final int maxReps;
  final int restSeconds;

  /// Añadido o sustituido por el usuario: se conserva al actualizar el plan.
  final bool isCustom;

  factory PlanExercise.fromMap(Map<String, dynamic> m) => PlanExercise(
    exercise: Exercise.fromMap(Map<String, dynamic>.from(m['exercise'])),
    sets: (m['sets'] as num?)?.toInt() ?? 3,
    minReps: (m['minReps'] as num?)?.toInt() ?? 8,
    maxReps: (m['maxReps'] as num?)?.toInt() ?? 12,
    restSeconds: (m['restSeconds'] as num?)?.toInt() ?? 90,
    isCustom: m['isCustom'] as bool? ?? false,
  );

  Map<String, dynamic> toMap() => {
    'exercise': exercise.toMap(),
    'sets': sets,
    'minReps': minReps,
    'maxReps': maxReps,
    'restSeconds': restSeconds,
    'isCustom': isCustom,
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
