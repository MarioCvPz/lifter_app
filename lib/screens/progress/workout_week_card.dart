import 'package:flutter/material.dart';

import '../../data/progress/week_summary.dart';
import 'day_circles.dart';

/// Tarjeta "Entrenos" ("3 de 4") con un círculo por día (ver
/// [WorkoutStatusCircle] para los colores).
class WorkoutWeekCard extends StatelessWidget {
  const WorkoutWeekCard({super.key, required this.summary});

  final WeekSummary summary;

  @override
  Widget build(BuildContext context) {
    return WeekDaysCard(
      title: 'Entrenos',
      count: '${summary.doneWorkouts} de ${summary.plannedWorkouts}',
      circles: [
        for (final status in summary.workoutStatuses)
          WorkoutStatusCircle(status: status),
      ],
    );
  }
}
