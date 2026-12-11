import 'package:flutter/material.dart';

import '../../data/store/app_store.dart';
import '../../data/workouts/routine_generator.dart';
import '../../models/models.dart';
import '../../widgets/brand.dart';
import 'plan_view.dart';
import 'steps/activity_step.dart';
import 'steps/availability_step.dart';
import 'steps/equipment_step.dart';
import 'steps/experience_step.dart';
import 'steps/goal_step.dart';
import 'steps/injuries_step.dart';
import 'steps/personal_step.dart';
import 'steps/physical_step.dart';
import '../../widgets/responsive.dart';

/// Cuestionario inicial. Las respuestas se guardan en [_draft] y no llegan
/// a Firestore hasta pulsar "Empezar".
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _stepCount = 8;

  late UserProfile _draft;
  int _step = 0;
  bool _loaded = false;

  /// Mientras es null se ven las preguntas; si no, "Tu plan". Es el mismo
  /// que se guarda, así se guarda lo que el usuario ha visto.
  TrainingPlan? _plan;

  bool _saving = false;

  /// Se muestra encima de los botones (un SnackBar los taparía).
  String? _error;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    // app.dart solo abre esta pantalla con sesión.
    final user = SessionScope.of(context).user!;
    _draft = user.copy();
    _draft.daysPerWeek = _draft.trainingDays.length;
    _loaded = true;
  }

  String? _validateStep() => switch (_step) {
    0 => PersonalStep.validate(_draft),
    2 => PhysicalStep.validate(_draft),
    5 => AvailabilityStep.validate(_draft),
    6 => EquipmentStep.validate(_draft),
    _ => null,
  };

  void _next() {
    final error = _validateStep();
    final store = SessionScope.of(context);
    setState(() {
      _error = error;
      if (error != null) return;
      if (_step < _stepCount - 1) {
        _step++;
      } else {
        _plan = RoutineGenerator.generate(_draft, store.exercises);
      }
    });
  }

  /// Vuelve a la primera pregunta conservando las respuestas.
  void _changeAnswers() => setState(() {
    _error = null;
    _plan = null;
    _step = 0;
  });

  /// Si va bien, app.dart cambia solo a la pantalla principal.
  Future<void> _start(TrainingPlan plan) async {
    // Antes del await: después, el context puede no ser válido.
    final store = SessionScope.of(context);
    setState(() {
      _saving = true;
      _error = null;
    });
    _draft
      ..name = _draft.name.trim()
      ..surname = _draft.surname.trim();
    final error = await store.completeOnboarding(_draft, plan);
    // Si ha ido bien, esta pantalla ya no existe.
    if (!mounted) return;
    setState(() {
      _saving = false;
      _error = error;
    });
  }

  void _back() => setState(() {
    _error = null;
    _step--;
  });

  /// Quita el error, que ya puede no ser cierto.
  void _onChanged() => setState(() => _error = null);

  Widget _currentStep() {
    // Cada paso es un widget nuevo: así sus campos se crean con los valores
    // del borrador al volver atrás.
    final key = ValueKey(_step);
    return switch (_step) {
      0 => PersonalStep(key: key, profile: _draft, onChanged: _onChanged),
      1 => GoalStep(key: key, profile: _draft, onChanged: _onChanged),
      2 => PhysicalStep(key: key, profile: _draft, onChanged: _onChanged),
      3 => ActivityStep(key: key, profile: _draft, onChanged: _onChanged),
      4 => ExperienceStep(key: key, profile: _draft, onChanged: _onChanged),
      5 => AvailabilityStep(key: key, profile: _draft, onChanged: _onChanged),
      6 => EquipmentStep(key: key, profile: _draft, onChanged: _onChanged),
      _ => InjuriesStep(key: key, profile: _draft, onChanged: _onChanged),
    };
  }

  @override
  Widget build(BuildContext context) {
    final plan = _plan;
    return Scaffold(
      body: SafeArea(
        child: ResponsiveBody(
          child: plan == null
              ? _questions()
              : PlanView(
                  profile: _draft,
                  plan: plan,
                  saving: _saving,
                  error: _error,
                  onStart: () => _start(plan),
                  onChangeAnswers: _changeAnswers,
                ),
        ),
      ),
    );
  }

  Widget _questions() {
    return Column(
      children: [
        _ProgressHeader(step: _step, stepCount: _stepCount),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: _currentStep(),
          ),
        ),
        _NavigationButtons(
          error: _error,
          canGoBack: _step > 0,
          isLastStep: _step == _stepCount - 1,
          onBack: _back,
          onNext: _next,
        ),
      ],
    );
  }
}

class _ProgressHeader extends StatelessWidget {
  const _ProgressHeader({required this.step, required this.stepCount});

  final int step;
  final int stepCount;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Paso ${step + 1} de $stepCount',
            style: text.labelLarge?.copyWith(color: scheme.secondary),
          ),
          const SizedBox(height: 8),
          ThinProgress(value: (step + 1) / stepCount),
        ],
      ),
    );
  }
}

class _NavigationButtons extends StatelessWidget {
  const _NavigationButtons({
    required this.error,
    required this.canGoBack,
    required this.isLastStep,
    required this.onBack,
    required this.onNext,
  });

  final String? error;
  final bool canGoBack;

  final bool isLastStep;
  final VoidCallback onBack;
  final VoidCallback onNext;

  @override
  Widget build(BuildContext context) {
    final message = error;
    final scheme = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (message != null)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                message,
                textAlign: TextAlign.center,
                style: TextStyle(color: scheme.error),
              ),
            ),
          _buttons(),
        ],
      ),
    );
  }

  Widget _buttons() {
    return Row(
      children: [
        if (canGoBack) ...[
          Expanded(
            child: OutlinedButton(
              onPressed: onBack,
              child: const Text('Atrás'),
            ),
          ),
          const SizedBox(width: 12),
        ],
        Expanded(
          child: FilledButton(
            onPressed: onNext,
            child: Text(isLastStep ? 'Ver mi plan' : 'Siguiente'),
          ),
        ),
      ],
    );
  }
}
