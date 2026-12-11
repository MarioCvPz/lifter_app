part of 'models.dart';

// Perfil del usuario (`users/{uid}`), su rol y las opciones del
// cuestionario inicial.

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
    this.stepsGoal = defaultStepsGoal,
    this.trainerCode,
  });

  /// Objetivo de pasos diario si el perfil no tiene uno.
  static const defaultStepsGoal = 10000;

  /// Límites del objetivo de pasos que puede poner el usuario.
  static const minStepsGoal = 1000;
  static const maxStepsGoal = 25000;

  /// Mensaje de error si [goal] no es un objetivo de pasos válido, o null.
  static String? validateStepsGoal(int goal) {
    if (goal < minStepsGoal || goal > maxStepsGoal) {
      return 'El objetivo tiene que estar entre 1.000 y 25.000 pasos.';
    }
    return null;
  }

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

  /// Pasos al día que quiere alcanzar (para la pestaña Progreso).
  int stepsGoal;

  /// Código activo de un entrenador (`trainerCodes/{code}`), o null si no
  /// es entrenador o aún no ha abierto "Mi código".
  String? trainerCode;

  /// Edad en años, o `null` mientras no haya fecha de nacimiento.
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
    // Los perfiles de antes de la pestaña Progreso no tienen objetivo.
    stepsGoal: (m['stepsGoal'] as num?)?.toInt() ?? defaultStepsGoal,
    trainerCode: m['trainerCode'] as String?,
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
      'stepsGoal': stepsGoal,
      'trainerCode': trainerCode,
    };
  }
}

class AppUser {
  const AppUser({required this.uid, required this.profile});

  final String uid;
  final UserProfile profile;
}
