import 'package:flutter/material.dart';

import '../../data/store/app_store.dart';
import '../../data/progress/stats.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/help.dart';
import 'day_workout_card.dart';
import 'today_strip.dart';
import 'week_strip.dart';
import '../../widgets/responsive.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.onOpenNutrition});

  final VoidCallback? onOpenNutrition;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  /// 1 = lunes.
  int _selectedWeekday = DateTime.now().weekday;

  @override
  Widget build(BuildContext context) {
    final store = SessionScope.of(context);
    final workout = store.workoutFor(_selectedWeekday);
    final now = DateTime.now();
    final isToday = _selectedWeekday == now.weekday;
    // Fecha del día elegido en esta semana.
    final selectedDate = DateTime(
      now.year,
      now.month,
      now.day - now.weekday + _selectedWeekday,
    );
    final done = store.doneWorkoutOn(selectedDate);

    return Scaffold(
      appBar: const BrandAppBar(title: 'Inicio', help: HelpTopic.home),
      body: ListView(
        padding: Responsive.padding(
          context,
          const EdgeInsets.fromLTRB(16, 8, 16, 24),
        ),
        children: [
          Text(
            'Hola, ${store.user?.name ?? 'atleta'}',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
          const SizedBox(height: 12),
          _StatusPills(store: store),
          const SizedBox(height: 12),
          WeekStrip(
            trainingWeekdays: store.workoutWeekdays(now),
            selectedWeekday: _selectedWeekday,
            onSelected: (weekday) => setState(() => _selectedWeekday = weekday),
          ),
          const SizedBox(height: 16),
          TodayStrip(store: store, onOpenNutrition: widget.onOpenNutrition),
          if (workout != null || done != null) ...[
            const SizedBox(height: 24),
            SectionHeader(
              isToday
                  ? 'Entreno de hoy'
                  : ProfileOptions.weekdayNames[_selectedWeekday - 1],
            ),
            if (workout != null)
              DayWorkoutCard(workout: workout, date: selectedDate)
            // Día de descanso en el que entrenó igualmente.
            else if (done != null)
              CompletedWorkoutCard(workout: done, date: selectedDate),
          ],
        ],
      ),
    );
  }
}

class _StatusPills extends StatelessWidget {
  const _StatusPills({required this.store});

  final AppStore store;

  @override
  Widget build(BuildContext context) {
    final streak = store.streakDays();
    // Wrap: en pantallas estrechas la segunda etiqueta baja de línea.
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        StatusPill(
          label: '$streak ${streak == 1 ? 'día' : 'días'}',
          color: AppTheme.coral,
          icon: Icons.local_fire_department,
        ),
        StatusPill(
          label: store.todayStatus(DateTime.now()),
          color: Theme.of(context).colorScheme.secondary,
          dot: true,
        ),
      ],
    );
  }
}
