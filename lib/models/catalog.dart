part of 'models.dart';

// Ejercicios y alimentos del catálogo común (colecciones `exercises` y
// `foods` de Firestore).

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

/// Tipo de alimento. Sirve para filtrar el catálogo de nutrición. En
/// Firestore se guarda [name] (por ejemplo `"meat"`), como en [UserRole].
enum FoodCategory {
  meat('Carnes'),
  fish('Pescados y mariscos'),
  eggsDairy('Huevos y lácteos'),
  grains('Cereales y tubérculos'),
  legumes('Legumbres'),
  vegetables('Verduras'),
  fruits('Frutas'),
  nuts('Frutos secos y semillas'),
  fats('Aceites y grasas'),
  drinks('Bebidas'),
  sweets('Dulces y snacks'),
  supplements('Suplementos'),
  other('Otros');

  const FoodCategory(this.label);
  final String label;

  /// Los alimentos antiguos no tienen categoría: se tratan como [other].
  static FoodCategory fromName(String? name) {
    return FoodCategory.values.firstWhere(
      (c) => c.name == name,
      orElse: () => FoodCategory.other,
    );
  }
}

class Food {
  const Food({
    required this.id,
    required this.name,
    required this.kcalPer100,
    required this.proteinPer100,
    required this.carbsPer100,
    required this.fatPer100,
    this.category = FoodCategory.other,
  });

  final String id;
  final String name;
  final double kcalPer100;
  final double proteinPer100;
  final double carbsPer100;
  final double fatPer100;
  final FoodCategory category;

  factory Food.fromMap(Map<String, dynamic> m) => Food(
    id: m['id'] as String,
    name: m['name'] as String,
    kcalPer100: (m['kcalPer100'] as num).toDouble(),
    proteinPer100: (m['proteinPer100'] as num).toDouble(),
    carbsPer100: (m['carbsPer100'] as num).toDouble(),
    fatPer100: (m['fatPer100'] as num).toDouble(),
    category: FoodCategory.fromName(m['category'] as String?),
  );

  Map<String, dynamic> toMap() => {
    'id': id,
    'name': name,
    'category': category.name,
    'kcalPer100': kcalPer100,
    'proteinPer100': proteinPer100,
    'carbsPer100': carbsPer100,
    'fatPer100': fatPer100,
  };
}
