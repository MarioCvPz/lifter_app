import 'package:flutter/material.dart';

import '../../data/store/app_store.dart';
import '../../data/progress/stats.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/brand.dart';
import '../workouts/live_workout_screen.dart';
import '../workouts/workout_preview_screen.dart';
import '../workouts/workout_summary_screen.dart';

/// Tarjeta del entreno del plan para el día [date]. Según ese día:
/// - hecho: [CompletedWorkoutCard], que abre el resumen;
/// - hoy o más adelante: botón "Empezar entrenamiento". Un día futuro se
///   puede adelantar (por ejemplo, cambiar pierna por otro día si hoy no
///   se encuentra bien) y se guarda con la fecha de hoy;
/// - ya pasado sin entrenar: "No hecho" y botón para completarlo (se
///   guarda con la fecha de ese día, no con la de hoy).
class DayWorkoutCard extends StatelessWidget {
  const DayWorkoutCard({super.key, required this.workout, required this.date});

  final DayWorkout workout;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final done = SessionScope.of(context).doneWorkoutOn(date);
    if (done != null) return CompletedWorkoutCard(workout: done, date: date);

    final now = DateTime.now();
    final isEmpty = workout.routine.exercises.isEmpty;
    return _WorkoutCardFrame(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => WorkoutPreviewScreen(workout: workout, date: date),
        ),
      ),
      dayLabel: dayLabelFor(date, now),
      name: workout.name,
      countLabel: isEmpty
          ? 'Este día aún no tiene ejercicios.'
          : workout.exerciseCountLabel,
      fromTrainer: workout.fromTrainer,
      bottom: _bottom(context, now, isEmpty),
    );
  }

  /// Lo de abajo de la tarjeta: completar si el día ya pasó; si no, empezar.
  Widget _bottom(BuildContext context, DateTime now, bool isEmpty) {
    // El botón abre directamente el entreno, sin vista previa.
    void start() => startDayWorkout(context, workout, date: date);

    if (date.isBefore(DateUtils.dateOnly(now))) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _LeftPill(
            StatusPill(
              label: 'No hecho',
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              icon: Icons.remove_circle_outline,
            ),
          ),
          const SizedBox(height: 12),
          FilledButton.tonalIcon(
            onPressed: isEmpty ? null : start,
            icon: const Icon(Icons.history),
            label: const Text('Completar entrenamiento'),
          ),
        ],
      );
    }
    return FilledButton.icon(
      onPressed: isEmpty ? null : start,
      icon: const Icon(Icons.play_arrow_rounded),
      label: const Text('Empezar entrenamiento'),
    );
  }
}

/// Tarjeta de un entreno ya hecho: nombre, ejercicios que hizo y la
/// etiqueta "Completado". Al tocarla se abre su resumen.
class CompletedWorkoutCard extends StatelessWidget {
  const CompletedWorkoutCard({
    super.key,
    required this.workout,
    required this.date,
  });

  final Workout workout;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final count = workout.exercises.length;
    return _WorkoutCardFrame(
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => WorkoutSummaryScreen(workout: workout),
        ),
      ),
      dayLabel: dayLabelFor(date, DateTime.now()),
      name: workout.name,
      countLabel: '$count ${count == 1 ? 'ejercicio' : 'ejercicios'}',
      // Mismo coral que el círculo de "hecho" en la tira de días.
      bottom: const _LeftPill(
        StatusPill(
          label: 'Completado',
          color: AppTheme.coral,
          icon: Icons.check_circle,
        ),
      ),
    );
  }
}

/// Pone una etiqueta a la izquierda (el botón, en cambio, ocupa todo el
/// ancho de la tarjeta).
class _LeftPill extends StatelessWidget {
  const _LeftPill(this.pill);

  final Widget pill;

  @override
  Widget build(BuildContext context) =>
      Align(alignment: Alignment.centerLeft, child: pill);
}

/// Lo común de las dos tarjetas: día, nombre, número de ejercicios y lo de
/// abajo ([bottom]: un botón o una etiqueta).
class _WorkoutCardFrame extends StatelessWidget {
  const _WorkoutCardFrame({
    required this.onTap,
    required this.dayLabel,
    required this.name,
    required this.countLabel,
    required this.bottom,
    this.fromTrainer = false,
  });

  final VoidCallback onTap;
  final String dayLabel;
  final String name;
  final String countLabel;
  final Widget bottom;
  final bool fromTrainer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = Theme.of(context).colorScheme.onSurfaceVariant;
    return Card(
      margin: EdgeInsets.zero,
      // Para que el efecto al pulsar no se salga de las esquinas redondas.
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (fromTrainer) ...[
                const Align(
                  alignment: Alignment.centerLeft,
                  child: StatusPill(
                    label: 'De tu entrenador',
                    color: AppTheme.coral,
                    icon: Icons.person,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              Text(dayLabel, style: text.labelLarge?.copyWith(color: muted)),
              const SizedBox(height: 4),
              Text(
                name,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
              ),
              const SizedBox(height: 4),
              Text(countLabel, style: text.bodyMedium?.copyWith(color: muted)),
              const SizedBox(height: 16),
              bottom,
            ],
          ),
        ),
      ),
    );
  }
}
