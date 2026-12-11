import 'package:flutter/material.dart';

import '../../data/workouts/workout_draft.dart';
import '../../models/models.dart';

/// Tabla de series: Serie | Peso | Reps. La usan el historial de un
/// ejercicio y el resumen de un entreno.
class SetsTable extends StatelessWidget {
  const SetsTable({super.key, required this.sets});

  final List<WorkoutSet> sets;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final header = text.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final bold = text.bodyMedium?.copyWith(fontWeight: FontWeight.w600);
    TableRow row(List<String> cells, TextStyle? style) => TableRow(
      children: [
        for (final cell in cells)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Text(cell, style: style),
          ),
      ],
    );
    return Table(
      // La columna "Serie" es más estrecha que las otras dos.
      columnWidths: const {0: FlexColumnWidth(1), 1: FlexColumnWidth(2)},
      children: [
        row(['Serie', 'Peso', 'Reps'], header),
        for (final (i, s) in sets.indexed)
          row(['${i + 1}', '${formatKg(s.weightKg)} kg', '${s.reps}'], bold),
      ],
    );
  }
}
