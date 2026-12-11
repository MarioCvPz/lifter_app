import 'package:flutter/material.dart';

import '../../data/store/app_store.dart';
import '../../data/progress/stats.dart';
import '../../theme/app_theme.dart';
import '../../widgets/brand.dart';
import '../../widgets/coach_badge.dart';

/// Calorías y agua en dos columnas iguales, para que las barras queden
/// alineadas.
class TodayStrip extends StatelessWidget {
  const TodayStrip({super.key, required this.store, this.onOpenNutrition});

  final AppStore store;

  final VoidCallback? onOpenNutrition;

  static const _glassMl = 250;

  /// Solo sale un aviso si este vaso cruza un límite.
  void _addGlass(BuildContext context) {
    final before = store.waterMl;
    store.addWater(_glassMl);
    final message = store.waterMessage(before, store.waterMl);
    if (message == null) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final kcal = store.macrosFor(DateTime.now()).kcal;
    final kcalGoal = store.macroTargets().kcal;
    final waterGoal = store.waterGoalMl;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _card(context, kcal: kcal, kcalGoal: kcalGoal, waterGoal: waterGoal),
        // Las calorías las ha fijado el entrenador.
        if (store.nutritionByCoach)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: CoachBadge(label: store.coachLabel),
          ),
      ],
    );
  }

  /// La tarjeta con las calorías y el agua de hoy.
  Widget _card(
    BuildContext context, {
    required double kcal,
    required double kcalGoal,
    required int waterGoal,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          children: [
            Expanded(
              child: _TodayStat(
                icon: Icons.local_fire_department,
                iconColor: scheme.tertiary,
                title: 'Calorías',
                value: kcal.toStringAsFixed(0),
                unit: '/ ${kcalGoal.toStringAsFixed(0)} kcal',
                progress: _ratio(kcal, kcalGoal),
                onTap: onOpenNutrition,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _TodayStat(
                icon: Icons.water_drop,
                iconColor: scheme.primaryFixed,
                title: 'Agua',
                value: formatLiters(store.waterMl),
                unit: '/ ${formatLiters(waterGoal)} L',
                progress: _ratio(
                  store.waterMl.toDouble(),
                  waterGoal.toDouble(),
                ),
                trailing: _WaterButtons(
                  onRemove: store.waterMl == 0
                      ? null
                      : () => store.addWater(-_glassMl),
                  onAdd: () => _addGlass(context),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  static double _ratio(double value, double goal) =>
      goal <= 0 ? 0 : (value / goal).clamp(0.0, 1.0);
}

class _TodayStat extends StatelessWidget {
  const _TodayStat({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.value,
    required this.unit,
    required this.progress,
    this.trailing,
    this.onTap,
  });

  /// Alto fijo: con o sin botones, las cifras y las barras empiezan a la misma
  /// altura en las dos columnas.
  static const _headerHeight = 36.0;

  final IconData icon;
  final Color iconColor;
  final String title;
  final String value;
  final String unit;
  final double progress;
  final Widget? trailing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    final extra = trailing;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppTheme.radius),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            height: _headerHeight,
            child: Row(
              children: [
                Icon(icon, size: 18, color: iconColor),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    title,
                    overflow: TextOverflow.ellipsis,
                    style: text.labelLarge,
                  ),
                ),
                ?extra,
              ],
            ),
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text.rich(
              TextSpan(
                text: value,
                style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                children: [
                  TextSpan(
                    text: ' $unit',
                    style: text.labelSmall?.copyWith(
                      color: scheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
          ThinProgress(value: progress, color: iconColor),
        ],
      ),
    );
  }
}

/// Un vaso de 250 ml.
class _WaterButtons extends StatelessWidget {
  const _WaterButtons({required this.onRemove, required this.onAdd});

  final VoidCallback? onRemove;
  final VoidCallback onAdd;

  static const _density = VisualDensity(horizontal: -4, vertical: -4);

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton.filledTonal(
          tooltip: 'Quitar 250 ml',
          visualDensity: _density,
          iconSize: 16,
          onPressed: onRemove,
          icon: const Icon(Icons.remove),
        ),
        const SizedBox(width: 4),
        IconButton.filledTonal(
          tooltip: 'Añadir 250 ml',
          visualDensity: _density,
          iconSize: 16,
          onPressed: onAdd,
          icon: const Icon(Icons.add),
        ),
      ],
    );
  }
}
