import 'package:flutter/material.dart';

import '../../data/store/app_store.dart';
import '../../data/progress/stats.dart';
import '../../data/progress/week_summary.dart';
import '../../widgets/brand.dart';
import '../../widgets/help.dart';
import '../home/day_workout_card.dart';
import 'live_workout_screen.dart';
import 'week_days_strip.dart';
import '../../widgets/responsive.dart';

/// Pestaña Entrenamientos: la semana con el estado de cada día (hecho, no
/// hecho, pendiente o descanso) y la tarjeta del día elegido. Un día hecho
/// abre el resumen de lo que se registró.
class WorkoutsScreen extends StatefulWidget {
  const WorkoutsScreen({super.key});

  /// Semanas hacia delante que se pueden ver (para mirar lo que toca).
  static const maxWeeksAhead = 4;

  @override
  State<WorkoutsScreen> createState() => _WorkoutsScreenState();
}

class _WorkoutsScreenState extends State<WorkoutsScreen> {
  /// Semana que se ve: 0 = esta, -1 = la pasada, 1 = la siguiente…
  int _weekOffset = 0;

  /// Día elegido. Empieza en hoy.
  DateTime _selected = DateUtils.dateOnly(DateTime.now());

  /// Cambia de semana y elige el mismo día de la semana en la nueva.
  void _moveWeek(int weeks) {
    setState(() {
      _weekOffset += weeks;
      _selected = DateTime(
        _selected.year,
        _selected.month,
        _selected.day + 7 * weeks,
      );
    });
  }

  void _goToToday() {
    setState(() {
      _weekOffset = 0;
      _selected = DateUtils.dateOnly(DateTime.now());
    });
  }

  @override
  Widget build(BuildContext context) {
    final store = SessionScope.of(context);
    final now = DateTime.now();
    final thisMonday = WeekSummary.mondayOf(now);
    final summary = store.weekSummary(
      DateTime(
        thisMonday.year,
        thisMonday.month,
        thisMonday.day + 7 * _weekOffset,
      ),
      today: now,
    );
    final weeksBack = WeekSummary.weeksBackAllowed(store.accountCreatedAt, now);
    // "Registrar" solo sale en un día sin entreno del plan y sin entreno
    // hecho: así no se guardan dos entrenos en el mismo día.
    final canRegister =
        store.workoutFor(_selected.weekday) == null &&
        store.doneWorkoutOn(_selected) == null;

    return Scaffold(
      appBar: const BrandAppBar(
        title: 'Entrenamientos',
        help: HelpTopic.workouts,
      ),
      floatingActionButtonLocation: const ContentEndFabLocation(),
      floatingActionButton: canRegister
          ? FloatingActionButton.extended(
              onPressed: () {
                // Se guarda en el día elegido, no siempre en hoy.
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => LiveWorkoutScreen(date: _selected),
                  ),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Registrar'),
            )
          : null,
      body: ListView(
        padding: Responsive.padding(
          context,
          const EdgeInsets.fromLTRB(16, 8, 16, 88),
        ),
        children: [
          WeekDaysStrip(
            summary: summary,
            selected: _selected,
            onSelected: (day) => setState(() => _selected = day),
          ),
          _WeekNav(
            onPrevious: -_weekOffset < weeksBack ? () => _moveWeek(-1) : null,
            onToday: DateUtils.isSameDay(_selected, now) ? null : _goToToday,
            onNext: _weekOffset < WorkoutsScreen.maxWeeksAhead
                ? () => _moveWeek(1)
                : null,
          ),
          const SizedBox(height: 8),
          _SelectedDay(store: store, date: _selected),
        ],
      ),
    );
  }
}

/// "‹ Semana anterior · Hoy · Semana siguiente ›". Un botón a null sale
/// desactivado.
class _WeekNav extends StatelessWidget {
  const _WeekNav({
    required this.onPrevious,
    required this.onToday,
    required this.onNext,
  });

  final VoidCallback? onPrevious;
  final VoidCallback? onToday;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _NavButton('‹ Semana anterior', onPrevious, Alignment.centerLeft),
        _NavButton('Hoy', onToday, Alignment.center),
        _NavButton('Semana siguiente ›', onNext, Alignment.centerRight),
      ],
    );
  }
}

/// Un botón de [_WeekNav]. Cada uno ocupa un tercio de la fila y, si en un
/// móvil estrecho no cabe el texto, lo encoge (FittedBox) en vez de salirse.
class _NavButton extends StatelessWidget {
  const _NavButton(this.label, this.onPressed, this.alignment);

  final String label;
  final VoidCallback? onPressed;
  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Align(
        alignment: alignment,
        child: TextButton(
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            textStyle: Theme.of(context).textTheme.labelMedium,
          ),
          onPressed: onPressed,
          child: FittedBox(fit: BoxFit.scaleDown, child: Text(label)),
        ),
      ),
    );
  }
}

/// La tarjeta del día elegido: el entreno del plan (hecho, no hecho o
/// pendiente), un entreno libre si lo hizo en un día de descanso, o el
/// aviso de descanso.
class _SelectedDay extends StatelessWidget {
  const _SelectedDay({required this.store, required this.date});

  final AppStore store;
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final planned = store.workoutFor(date.weekday);
    if (planned != null) return DayWorkoutCard(workout: planned, date: date);

    final done = store.doneWorkoutOn(date);
    if (done != null) return CompletedWorkoutCard(workout: done, date: date);

    return const Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Text(
          'Día de descanso.\n'
          'Si quieres entrenar igualmente, pulsa "Registrar".',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
