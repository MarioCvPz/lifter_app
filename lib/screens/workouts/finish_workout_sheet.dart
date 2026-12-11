import 'package:flutter/material.dart';

import '../../data/workouts/workout_draft.dart';

/// Resumen antes de guardar. Devuelve true con "Guardar" y false si sigue
/// entrenando (o la cierra). La duración no se escribe: la pone el
/// cronómetro.
Future<bool> showFinishWorkoutSheet(
  BuildContext context, {
  required WorkoutDraft draft,
  required int durationMin,
}) async {
  final save = await showModalBottomSheet<bool>(
    context: context,
    showDragHandle: true,
    builder: (_) => _FinishWorkoutSheet(draft: draft, durationMin: durationMin),
  );
  return save ?? false;
}

/// True con "Sí"; false con "Solo hoy" o al cerrarlo.
Future<bool> askSaveChanges(
  BuildContext context, {
  required String target,
}) async {
  final save = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('Has cambiado ejercicios'),
      content: Text(
        '¿Quieres guardar estos cambios en $target para la próxima vez?',
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Solo hoy'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Sí'),
        ),
      ],
    ),
  );
  return save ?? false;
}

Future<bool> confirmDiscardWorkout(BuildContext context) async {
  final discard = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: const Text('¿Descartar entrenamiento?'),
      content: const Text('Perderás las series que has apuntado.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx, false),
          child: const Text('Seguir entrenando'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(ctx, true),
          child: const Text('Descartar'),
        ),
      ],
    ),
  );
  // Tocando fuera devuelve null: no se descarta.
  return discard ?? false;
}

class _FinishWorkoutSheet extends StatelessWidget {
  const _FinishWorkoutSheet({required this.draft, required this.durationMin});

  final WorkoutDraft draft;
  final int durationMin;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Terminar entrenamiento',
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          _SummaryLine('Duración', '$durationMin min'),
          _SummaryLine('Series hechas', '${draft.doneSets}'),
          _SummaryLine('Volumen', '${formatKg(draft.liftedKg)} kg'),
          _SummaryLine('Ejercicios', '${draft.doneExercises}'),
          const SizedBox(height: 24),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Guardar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Seguir entrenando'),
          ),
        ],
      ),
    );
  }
}

class _SummaryLine extends StatelessWidget {
  const _SummaryLine(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(child: Text(label)),
          Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
        ],
      ),
    );
  }
}
