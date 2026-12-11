import 'package:flutter/material.dart';

import '../../data/progress/week_summary.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../progress/day_circles.dart';

/// Los siete días de una semana en Entrenamientos: "Lun" y el número del
/// día dentro del círculo de su estado (los mismos colores que Progreso).
/// El día elegido lleva fondo y el nombre de hoy va en coral.
class WeekDaysStrip extends StatelessWidget {
  const WeekDaysStrip({
    super.key,
    required this.summary,
    required this.selected,
    required this.onSelected,
  });

  final WeekSummary summary;
  final DateTime selected;
  final ValueChanged<DateTime> onSelected;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (i, day) in summary.days.indexed)
          Expanded(
            child: _DayItem(
              day: day,
              status: summary.workoutStatuses[i],
              isSelected: DateUtils.isSameDay(day, selected),
              isToday: DateUtils.isSameDay(day, summary.today),
              onTap: () => onSelected(day),
            ),
          ),
      ],
    );
  }
}

class _DayItem extends StatelessWidget {
  const _DayItem({
    required this.day,
    required this.status,
    required this.isSelected,
    required this.isToday,
    required this.onTap,
  });

  final DateTime day;
  final WorkoutDayStatus status;
  final bool isSelected;
  final bool isToday;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // "Lunes" → "Lun", "Miércoles" → "Mié".
    final shortName = ProfileOptions.weekdayNames[day.weekday - 1].substring(
      0,
      3,
    );
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(AppTheme.radius),
    );
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2),
      child: Material(
        color: isSelected ? scheme.surfaceContainerHigh : Colors.transparent,
        shape: shape,
        child: InkWell(
          customBorder: shape,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Column(
              children: [
                Text(
                  shortName,
                  style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: isToday ? AppTheme.coral : scheme.onSurfaceVariant,
                    fontWeight: isToday || isSelected
                        ? FontWeight.w700
                        : FontWeight.normal,
                  ),
                ),
                const SizedBox(height: 6),
                WorkoutStatusCircle(status: status, label: '${day.day}'),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
