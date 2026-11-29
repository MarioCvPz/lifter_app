import 'dart:convert';

import 'package:flutter/services.dart';

import '../models/models.dart';

// El catálogo vive en Firestore. Este archivo solo sirve para la carga
// inicial desde assets/seed/catalog.json.

abstract final class CatalogCollections {
  static const exercises = 'exercises';
  static const foods = 'foods';
  static const templates = 'routineTemplates';
}

class CatalogSeed {
  const CatalogSeed({
    required this.exercises,
    required this.foods,
    required this.templates,
  });

  final List<Exercise> exercises;
  final List<Food> foods;
  final List<Routine> templates;

  static const assetPath = 'assets/seed/catalog.json';

  static Future<CatalogSeed> load() async {
    final json = await rootBundle.loadString(assetPath);
    return CatalogSeed.fromJson(jsonDecode(json) as Map<String, dynamic>);
  }

  factory CatalogSeed.fromJson(Map<String, dynamic> m) {
    final exercises = [
      for (final e in m['exercises'] as List)
        Exercise.fromMap(Map<String, dynamic>.from(e)),
    ];
    final byId = {for (final e in exercises) e.id: e};
    return CatalogSeed(
      exercises: exercises,
      foods: [
        for (final f in m['foods'] as List)
          Food.fromMap(Map<String, dynamic>.from(f)),
      ],
      templates: [
        for (final t in m['routineTemplates'] as List)
          Routine(
            id: t['id'] as String,
            name: t['name'] as String,
            description: t['description'] as String? ?? '',
            templateName: t['templateName'] as String? ?? 'Plantilla',
            recommendedDays: (t['recommendedDays'] as num?)?.toInt(),
            isTemplate: true,
            exercises: [
              for (final id in t['exerciseIds'] as List) byId[id as String]!,
            ],
          ),
      ],
    );
  }
}

/// En el orden en que se muestran.
const muscleGroups = [
  'Pecho',
  'Espalda',
  'Hombros',
  'Brazos',
  'Piernas',
  'Core',
];

/// Grupos en el orden de [muscleGroups] (y al final los demás) y, dentro
/// de cada uno, por orden alfabético.
Map<String, List<Exercise>> exercisesByMuscle(List<Exercise> exercises) {
  final others = {
    for (final e in exercises)
      if (!muscleGroups.contains(e.muscleGroup)) e.muscleGroup,
  }.toList()..sort();
  final groups = <String, List<Exercise>>{};
  for (final group in [...muscleGroups, ...others]) {
    final inGroup = [
      for (final e in exercises)
        if (e.muscleGroup == group) e,
    ]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    if (inGroup.isNotEmpty) groups[group] = inGroup;
  }
  return groups;
}

/// [group] null = todos.
List<Exercise> filterExercises(
  List<Exercise> exercises, {
  String query = '',
  String? group,
}) {
  final text = query.trim().toLowerCase();
  return [
    for (final e in exercises)
      if (e.name.toLowerCase().contains(text) &&
          (group == null || e.muscleGroup == group))
        e,
  ];
}
