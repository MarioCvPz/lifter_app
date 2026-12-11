import 'package:flutter/material.dart';

import '../../data/progress/stats.dart';
import '../../data/workouts/workout_draft.dart';
import 'live_workout_screen.dart';
import '../../widgets/responsive.dart';

/// Solo para ver: los ejercicios se cambian dentro del entrenamiento.
/// [date] es el día que se va a hacer (hoy o uno pasado sin hacer).
class WorkoutPreviewScreen extends StatelessWidget {
  const WorkoutPreviewScreen({
    super.key,
    required this.workout,
    required this.date,
  });

  final DayWorkout workout;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final exercises = workout.plannedExercises;
    return Scaffold(
      appBar: AppBar(title: Text(dayLabelFor(date, DateTime.now()))),
      body: ListView(
        padding: Responsive.padding(
          context,
          const EdgeInsets.fromLTRB(16, 8, 16, 24),
        ),
        children: [
          Text(
            workout.name,
            style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(workout.exerciseCountLabel, style: text.bodyMedium),
          const SizedBox(height: 12),
          for (var i = 0; i < exercises.length; i++)
            _PreviewTile(number: i + 1, item: exercises[i]),
        ],
      ),
      bottomNavigationBar: ResponsiveBar(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: FilledButton.icon(
              onPressed: exercises.isEmpty
                  ? null
                  : () => startDayWorkout(
                      context,
                      workout,
                      date: date,
                      replace: true,
                    ),
              icon: const Icon(Icons.play_arrow_rounded),
              label: const Text('Comenzar entrenamiento'),
            ),
          ),
        ),
      ),
    );
  }
}

class _PreviewTile extends StatelessWidget {
  const _PreviewTile({required this.number, required this.item});

  final int number;
  final DraftExercise item;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: CircleAvatar(
        radius: 14,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        child: Text('$number', style: const TextStyle(fontSize: 13)),
      ),
      title: Text(item.exercise.name),
      subtitle: Text(item.previewLabel),
    );
  }
}
