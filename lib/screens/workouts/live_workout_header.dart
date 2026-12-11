import 'package:flutter/material.dart';

import '../../data/workouts/workout_draft.dart';
import '../../widgets/help.dart';

/// "Terminar entrenamiento" no está aquí: es el botón del final de la lista.
enum WorkoutMenuAction {
  addExercise('Añadir ejercicio', Icons.add),
  discard('Descartar entrenamiento', Icons.delete_outline);

  const WorkoutMenuAction(this.label, this.icon);
  final String label;
  final IconData icon;
}

class LiveWorkoutAppBar extends StatelessWidget implements PreferredSizeWidget {
  const LiveWorkoutAppBar({
    super.key,
    required this.elapsed,
    required this.onRestTimer,
    required this.onMenu,
  });

  final Duration elapsed;

  /// Si es null, el botón sale desactivado.
  final VoidCallback? onRestTimer;

  final ValueChanged<WorkoutMenuAction> onMenu;

  @override
  Size get preferredSize => const Size.fromHeight(kToolbarHeight);

  @override
  Widget build(BuildContext context) {
    return AppBar(
      // Para salir se usa el menú o el botón atrás, que pregunta antes.
      automaticallyImplyLeading: false,
      leadingWidth: 96,
      leading: Center(child: _Clock(elapsed)),
      centerTitle: true,
      title: const Text('Entrenamiento'),
      actions: [
        const HelpButton(HelpTopic.registerWorkout),
        IconButton(
          tooltip: 'Temporizador de descanso',
          onPressed: onRestTimer,
          icon: const Icon(Icons.timer_outlined),
        ),
        PopupMenuButton<WorkoutMenuAction>(
          tooltip: 'Más opciones',
          onSelected: onMenu,
          itemBuilder: (_) => [
            for (final action in WorkoutMenuAction.values)
              PopupMenuItem(
                value: action,
                child: ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(action.icon),
                  title: Text(action.label),
                ),
              ),
          ],
        ),
      ],
    );
  }
}

/// Cifras de ancho fijo para que el texto no "baile" cada segundo.
class _Clock extends StatelessWidget {
  const _Clock(this.elapsed);

  final Duration elapsed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Text(
      formatClock(elapsed),
      style: Theme.of(context).textTheme.titleMedium?.copyWith(
        color: scheme.primary,
        fontWeight: FontWeight.w700,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}

class WorkoutSummaryHeader extends StatelessWidget {
  const WorkoutSummaryHeader({
    super.key,
    required this.name,
    required this.summary,
  });

  final String name;
  final String summary;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          name,
          style: text.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          summary,
          style: text.bodyMedium?.copyWith(color: scheme.onSurfaceVariant),
        ),
      ],
    );
  }
}
