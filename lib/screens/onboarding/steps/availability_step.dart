import 'package:flutter/material.dart';

import '../../../models/models.dart';
import '../onboarding_widgets.dart';

/// Pregunta 6: días y duración de la sesión.
class AvailabilityStep extends StatelessWidget {
  const AvailabilityStep({
    super.key,
    required this.profile,
    required this.onChanged,
  });

  final UserProfile profile;
  final VoidCallback onChanged;

  static String? validate(UserProfile profile) {
    final days = profile.trainingDays.length;
    if (days < ProfileOptions.minTrainingDays ||
        days > ProfileOptions.maxTrainingDays) {
      return 'Elige entre ${ProfileOptions.minTrainingDays} y '
          '${ProfileOptions.maxTrainingDays} días.';
    }
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final days = profile.trainingDays.length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const StepHeader(
          title: '¿Cuándo puedes entrenar?',
          subtitle: 'Elige entre 2 y 6 días.',
        ),
        WeekdayPicker(
          selected: profile.trainingDays,
          onChanged: (days) {
            profile.trainingDays = days;
            // Para que "Tu plan" use los días nuevos antes de guardar.
            profile.daysPerWeek = days.length;
            onChanged();
          },
        ),
        const SizedBox(height: 8),
        Text('Entrenarás $days ${days == 1 ? 'día' : 'días'} por semana'),
        const SizedBox(height: 24),
        Text('Tiempo por sesión', style: text.titleMedium),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            for (final minutes in ProfileOptions.sessionMinutes)
              ChoiceChip(
                label: Text(ProfileOptions.sessionLabel(minutes)),
                selected: profile.sessionMinutes == minutes,
                onSelected: (_) {
                  profile.sessionMinutes = minutes;
                  onChanged();
                },
              ),
          ],
        ),
      ],
    );
  }
}

/// 1 = lunes … 7 = domingo. Se usa también en "Editar perfil".
class WeekdayPicker extends StatelessWidget {
  const WeekdayPicker({
    super.key,
    required this.selected,
    required this.onChanged,
  });

  final List<int> selected;

  final ValueChanged<List<int>> onChanged;

  void _toggle(int day) {
    final days = {...selected};
    if (!days.remove(day)) days.add(day);
    onChanged(days.toList()..sort());
  }

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      spacing: 4,
      runSpacing: 4,
      children: [
        for (final day in ProfileOptions.trainingDays)
          FilterChip(
            label: Text(ProfileOptions.weekdayLabels[day - 1]),
            showCheckmark: false,
            visualDensity: VisualDensity.compact,
            labelPadding: const EdgeInsets.symmetric(horizontal: 2),
            selected: selected.contains(day),
            onSelected: (_) => _toggle(day),
          ),
      ],
    );
  }
}
