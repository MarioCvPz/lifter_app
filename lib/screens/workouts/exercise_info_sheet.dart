import 'package:flutter/material.dart';

import '../../data/store/app_store.dart';
import '../../data/common/formatters.dart';
import '../../data/progress/stats.dart';
import '../../models/models.dart';
import 'exercise_card.dart';
import 'sets_table.dart';

/// [showHistory] abre directamente la pestaña "Historial".
Future<void> showExerciseInfoSheet(
  BuildContext context,
  Exercise exercise, {
  bool showHistory = false,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (_) => DefaultTabController(
      length: 2,
      initialIndex: showHistory ? 1 : 0,
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height * 0.6,
        child: Column(
          children: [
            Text(exercise.name, style: Theme.of(context).textTheme.titleLarge),
            const TabBar(
              tabs: [
                Tab(text: 'Cómo hacerlo'),
                Tab(text: 'Historial'),
              ],
            ),
            Expanded(
              child: TabBarView(
                children: [_HowTo(exercise), _History(exercise)],
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

class _HowTo extends StatelessWidget {
  const _HowTo(this.exercise);

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final zones = exercise.stressedZones;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _InfoTile(
          Icons.accessibility_new,
          'Grupo muscular',
          exercise.muscleGroup,
        ),
        _InfoTile(Icons.fitness_center, 'Material', exercise.equipment),
        _InfoTile(Icons.swap_calls, 'Patrón', exercise.pattern.label),
        _InfoTile(
          Icons.category_outlined,
          'Tipo',
          exercise.isCompound ? 'Multiarticular' : 'Aislamiento',
        ),
        _InfoTile(Icons.signal_cellular_alt, 'Nivel', exercise.level),
        if (zones.isNotEmpty)
          _InfoTile(
            Icons.healing_outlined,
            'Zonas que carga',
            zones.join(', '),
          ),
      ],
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile(this.icon, this.label, this.value);

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      leading: Icon(icon),
      title: Text(label),
      subtitle: Text(value),
    );
  }
}

/// Una tarjeta por sesión en la que hizo el ejercicio, de la más reciente a
/// la más antigua.
class _History extends StatelessWidget {
  const _History(this.exercise);

  final Exercise exercise;

  @override
  Widget build(BuildContext context) {
    final history = SessionScope.of(context).historyOf(exercise.id);
    if (history.isEmpty) {
      return const Center(child: Text('Aún no hay historial.'));
    }
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final item in history)
          _SessionCard(
            sessionName: item.sessionName,
            date: item.date,
            entry: item.entry,
            coachReply: item.coachReply,
          ),
      ],
    );
  }
}

/// Nombre de la sesión y fecha arriba, y una tabla con Serie, Peso y Reps.
/// Debajo, el comentario del usuario y la respuesta de su entrenador si
/// los hay.
class _SessionCard extends StatelessWidget {
  const _SessionCard({
    required this.sessionName,
    required this.date,
    required this.entry,
    required this.coachReply,
  });

  final String sessionName;
  final DateTime date;
  final WorkoutExercise entry;
  final String? coachReply;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final muted = text.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    sessionName.toUpperCase(),
                    style: text.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Text(dateWithYear(date), style: muted),
              ],
            ),
            const SizedBox(height: 8),
            SetsTable(sets: entry.sets),
            if (entry.comment case final comment?) ...[
              const SizedBox(height: 8),
              Text('"$comment"', style: muted),
            ],
            if (coachReply case final reply?)
              TrainerNoteBox(reply, prefix: 'Tu entrenador: '),
          ],
        ),
      ),
    );
  }
}
