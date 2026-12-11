import 'package:flutter/material.dart';

import '../../data/progress/week_summary.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';

/// Tamaño de cada círculo de día.
const dayCircleSize = 32.0;

/// Tarjeta de Progreso con título, contador a la derecha ("3 de 4"), los
/// siete círculos de la semana y, opcionalmente, algo debajo (la leyenda).
/// La usan las tarjetas de Entrenos y de Nutrición.
class WeekDaysCard extends StatelessWidget {
  const WeekDaysCard({
    super.key,
    required this.title,
    required this.count,
    required this.circles,
    this.footer,
  });

  final String title;
  final String count;

  /// Siete círculos, de lunes a domingo.
  final List<Widget> circles;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final extra = footer;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(title, style: text.titleMedium)),
                Text(count, style: text.labelLarge),
              ],
            ),
            const SizedBox(height: 12),
            _WeekRow(circles: circles),
            if (extra != null) ...[const SizedBox(height: 12), extra],
          ],
        ),
      ),
    );
  }
}

/// Los siete círculos con la letra del día (L … D) debajo.
class _WeekRow extends StatelessWidget {
  const _WeekRow({required this.circles});

  final List<Widget> circles;

  @override
  Widget build(BuildContext context) {
    final style = Theme.of(context).textTheme.labelSmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        for (final (i, circle) in circles.indexed)
          Column(
            children: [
              circle,
              const SizedBox(height: 4),
              Text(ProfileOptions.weekdayLabels[i], style: style),
            ],
          ),
      ],
    );
  }
}

/// Círculo de un día: relleno ([fill]) o solo con borde ([border]), y con
/// un icono o un texto pequeño dentro. Sin los dos, solo se ve [child].
class DayCircle extends StatelessWidget {
  const DayCircle({super.key, this.fill, this.border, this.child});

  final Color? fill;
  final Color? border;
  final Widget? child;

  @override
  Widget build(BuildContext context) {
    final borderColor = border;
    return Container(
      width: dayCircleSize,
      height: dayCircleSize,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: fill,
        border: borderColor == null
            ? null
            : Border.all(color: borderColor, width: 2),
      ),
      child: child,
    );
  }
}

/// Círculo del estado de entreno de un día. Es el único sitio que decide
/// cómo se ve, para que Progreso y Entrenamientos sean iguales. Hay tres
/// tipos:
/// - completo: relleno coral;
/// - incompleto (pendiente o no hecho): borde gris;
/// - descanso: sin círculo.
///
/// Sin [label] (Progreso), el completo lleva ✓. Con [label] (el número del
/// día en Entrenamientos) llevan ese número, y el descanso solo el número.
class WorkoutStatusCircle extends StatelessWidget {
  const WorkoutStatusCircle({super.key, required this.status, this.label});

  final WorkoutDayStatus status;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final text = label;
    // Texto dentro del círculo, del color que toque.
    Widget? inside(Color color) => text == null
        ? null
        : Text(
            text,
            style: TextStyle(color: color, fontWeight: FontWeight.w700),
          );

    return switch (status) {
      WorkoutDayStatus.done => DayCircle(
        fill: AppTheme.coral,
        child:
            inside(Colors.white) ??
            const Icon(Icons.check, size: 18, color: Colors.white),
      ),
      WorkoutDayStatus.pending || WorkoutDayStatus.missed => DayCircle(
        border: scheme.outlineVariant,
        child: inside(scheme.onSurface),
      ),
      WorkoutDayStatus.rest => DayCircle(
        child: inside(scheme.onSurfaceVariant),
      ),
    };
  }
}

/// Una entrada de la leyenda: el círculo pequeño y su texto.
class LegendItem extends StatelessWidget {
  const LegendItem({super.key, required this.circle, required this.label});

  final Widget circle;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // La leyenda usa los mismos círculos, pero a la mitad de tamaño.
        SizedBox.square(
          dimension: dayCircleSize / 2,
          child: FittedBox(child: circle),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: Theme.of(context).textTheme.labelMedium?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}
