import 'package:flutter/material.dart';

import '../../data/common/formatters.dart';
import '../../models/models.dart';
import 'sets_table.dart';
import '../../widgets/responsive.dart';

/// Resumen de un entreno hecho: fecha, duración y, por cada ejercicio, sus
/// series y el comentario. Solo se puede ver: un entreno hecho no se borra.
class WorkoutSummaryScreen extends StatelessWidget {
  const WorkoutSummaryScreen({super.key, required this.workout});

  final Workout workout;

  @override
  Widget build(BuildContext context) {
    final count = workout.exercises.length;
    return Scaffold(
      appBar: AppBar(title: Text(workout.name)),
      body: ListView(
        padding: Responsive.padding(context, const EdgeInsets.all(16)),
        children: [
          Text(
            '${dateWithYear(workout.date)} · ${workout.durationMin} min · '
            '$count ${count == 1 ? 'ejercicio' : 'ejercicios'}',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 12),
          for (final entry in workout.exercises) _ExerciseSummary(entry),
        ],
      ),
    );
  }
}

/// Un ejercicio del entreno: nombre, tabla de series y comentario.
class _ExerciseSummary extends StatelessWidget {
  const _ExerciseSummary(this.entry);

  final WorkoutExercise entry;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.exercise.name,
              style: text.titleSmall?.copyWith(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 8),
            SetsTable(sets: entry.sets),
            if (entry.comment case final comment?) ...[
              const SizedBox(height: 8),
              Text(
                '"$comment"',
                style: text.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
