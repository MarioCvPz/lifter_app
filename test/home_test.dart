import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lifter_app/data/store/app_store.dart';
import 'package:lifter_app/data/progress/stats.dart';
import 'package:lifter_app/data/workouts/workout_draft.dart';
import 'package:lifter_app/models/models.dart';
import 'package:lifter_app/screens/home/home_screen.dart';
import 'package:lifter_app/screens/workouts/live_workout_screen.dart';
import 'package:lifter_app/screens/workouts/workout_summary_screen.dart';
import 'package:lifter_app/screens/workouts/workouts_screen.dart';
import 'package:lifter_app/theme/app_theme.dart';

import 'helpers.dart';

TrainingPlan planForToday() => TrainingPlan(
  generatedAt: DateTime(2026, 11, 10),
  days: [
    PlanDay(
      weekday: DateTime.now().weekday,
      type: PlanDayType.push,
      exercises: const [
        PlanExercise(
          exercise: bench,
          sets: 4,
          minReps: 8,
          maxReps: 12,
          restSeconds: 90,
        ),
      ],
    ),
  ],
);

/// Plan con un solo día, mañana: hoy es descanso.
TrainingPlan restToday() => TrainingPlan(
  generatedAt: DateTime(2026, 11, 10),
  days: [
    PlanDay(
      weekday: DateTime.now().weekday % 7 + 1,
      type: PlanDayType.push,
      exercises: const [],
    ),
  ],
);

AssignedRoutine trainerRoutine() => AssignedRoutine(
  id: 'a1',
  routine: const Routine(
    id: 'a1',
    name: 'Rutina de Marta',
    description: '',
    templateName: 'Entrenador',
    exercises: [squat],
  ),
  trainerId: 't1',
  trainerName: 'Marta',
  userId: 'u1',
  userName: 'Ana',
  createdAt: DateTime(2026, 11, 1),
);

void main() {
  final today = DateTime.now().weekday;
  // Un día que no es hoy, para el día de descanso.
  final restDay = today % 7 + 1;

  test('El entreno del día: entrenador, plan o descanso', () {
    final store = AppStore()
      ..user = profile()
      ..plan = planForToday();

    final fromPlan = store.workoutFor(today);
    expect(fromPlan?.fromTrainer, isFalse);
    expect(fromPlan?.routine.exercises, [bench]);
    expect(fromPlan?.name, 'Empuje');
    expect(fromPlan?.exerciseCountLabel, '1 ejercicio');
    expect(store.workoutFor(restDay), isNull);

    // La rutina del entrenador va en lugar del día del plan, pero no en
    // los días de descanso.
    store.assignedToMe.add(trainerRoutine());
    final fromTrainer = store.workoutFor(today);
    expect(fromTrainer?.fromTrainer, isTrue);
    expect(fromTrainer?.name, 'Rutina de Marta');
    expect(store.workoutFor(restDay), isNull);
  });

  test('La píldora de hoy: hecho, descanso u hora de entrenar', () {
    final now = DateTime.now();
    final store = AppStore()..user = profile();
    expect(store.todayStatus(now), endsWith(': hora de entrenar'));

    store.plan = planForToday();
    expect(store.todayStatus(now), endsWith(': hora de entrenar'));
    final tomorrow = now.add(const Duration(days: 1));
    expect(store.todayStatus(tomorrow), 'Hoy: descanso');

    // Si ha entrenado, manda eso aunque sea día de descanso.
    store.workouts.add(workoutOn(tomorrow));
    expect(store.todayStatus(tomorrow), 'Hoy: entreno hecho');
  });

  test('Los litros se muestran con hasta dos decimales y coma', () {
    expect(formatLiters(0), '0');
    expect(formatLiters(250), '0,25');
    expect(formatLiters(500), '0,5');
    expect(formatLiters(750), '0,75');
    expect(formatLiters(1000), '1');
    expect(formatLiters(1250), '1,25');
    expect(formatLiters(10000), '10');
    expect(formatLiters(2630), '2,63');
  });

  test('Mensajes del agua solo al cruzar el objetivo o el doble', () {
    // 70 kg → objetivo de 2.500 ml (35 ml por kg, redondeado).
    final store = AppStore()..user = profile(weightKg: 70);
    expect(store.waterGoalMl, 2500);

    expect(store.waterMessage(2250, 2500), '¡Objetivo de agua cumplido!');
    expect(store.waterMessage(2500, 2750), isNull); // ya estaba cumplido
    expect(
      store.waterMessage(4750, 5000),
      isNull,
    ); // justo el doble aún no avisa
    expect(
      store.waterMessage(5000, 5250),
      'Estás bebiendo mucha agua, ten cuidado',
    );
    expect(store.waterMessage(5250, 5500), isNull); // solo una vez
  });

  testWidgets('Inicio muestra el entreno de hoy y lo oculta en descanso', (
    tester,
  ) async {
    final store = AppStore()
      ..user = profile()
      ..plan = planForToday()
      ..assignedToMe.add(trainerRoutine());
    await pumpScreen(tester, store, const HomeScreen());

    expect(find.text('Entreno de hoy'), findsOneWidget);
    expect(find.text('De tu entrenador'), findsOneWidget);
    expect(find.text('Rutina de Marta'), findsOneWidget);
    expect(find.text('1 ejercicio'), findsOneWidget);
    expect(find.text('Sentadilla'), findsNothing);
    expect(
      find.text('Hoy · ${ProfileOptions.weekdayNames[today - 1]}'),
      findsOneWidget,
    );
    expect(find.text('Empezar entrenamiento'), findsOneWidget);

    final restDayNumber = DateTime.now()
        .add(Duration(days: restDay - today))
        .day;
    await tester.tap(find.text('$restDayNumber').first);
    await tester.pump();
    expect(find.text('Entreno de hoy'), findsNothing);
    expect(find.text('Empezar entrenamiento'), findsNothing);
  });

  test('El entreno hecho se encuentra solo en su fecha', () {
    final store = AppStore()..user = profile();
    final monday = DateTime(2026, 11, 23, 18, 30);
    expect(store.doneWorkoutOn(monday), isNull);

    store.workouts.add(workoutOn(monday));
    // Cuenta todo el día, no solo la hora exacta.
    expect(store.doneWorkoutOn(DateTime(2026, 11, 23))?.name, 'Sesión');
    expect(store.doneWorkoutOn(DateTime(2026, 11, 24)), isNull);
    // El mismo lunes de la semana siguiente no.
    expect(store.doneWorkoutOn(DateTime(2026, 11, 30)), isNull);
  });

  testWidgets('Inicio: el entreno hecho sale completado y sin botón', (
    tester,
  ) async {
    final store = AppStore()
      ..user = profile()
      ..plan = planForToday();
    store.workouts.add(
      workoutOn(
        DateTime.now(),
        exercises: const [
          WorkoutExercise(
            exercise: bench,
            sets: [WorkoutSet(reps: 8, weightKg: 60)],
          ),
          WorkoutExercise(
            exercise: squat,
            sets: [WorkoutSet(reps: 8, weightKg: 80)],
          ),
        ],
      ),
    );
    await pumpScreen(tester, store, const HomeScreen());

    expect(find.text('Completado'), findsOneWidget);
    // Los ejercicios que hizo (2), no los del plan (1).
    expect(find.text('2 ejercicios'), findsOneWidget);
    expect(find.text('Empezar entrenamiento'), findsNothing);
  });

  testWidgets('Inicio: un entreno en día de descanso también se ve', (
    tester,
  ) async {
    final store = AppStore()
      ..user = profile()
      ..plan = restToday();
    store.workouts.add(workoutOn(DateTime.now()));
    await pumpScreen(tester, store, const HomeScreen());

    expect(find.text('Completado'), findsOneWidget);
  });

  testWidgets('Entrenamientos: semana, resumen del hecho y "No hecho"', (
    tester,
  ) async {
    final store = AppStore()
      ..user = profile()
      ..plan = planForToday();
    store.workouts.add(workoutOn(DateTime.now()));
    await pumpScreen(tester, store, const WorkoutsScreen());

    // Hoy está hecho: la tarjeta sale completada y abre el resumen.
    expect(find.text('Completado'), findsOneWidget);
    await tester.tap(find.text('Completado'));
    await tester.pumpAndSettle();
    expect(find.byType(WorkoutSummaryScreen), findsOneWidget);
    expect(find.text('Press de banca'), findsOneWidget);
    expect(find.text('Serie'), findsOneWidget);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // El mismo día de la semana pasada tocaba y no entrenó.
    await tester.tap(find.text('‹ Semana anterior'));
    await tester.pumpAndSettle();
    expect(find.text('No hecho'), findsOneWidget);
    expect(find.text('Empezar entrenamiento'), findsNothing);
    // Se puede completar, y la vista previa no dice "Hoy".
    expect(find.text('Completar entrenamiento'), findsOneWidget);
    await tester.tap(find.text('No hecho'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Hoy'), findsNothing);
    await tester.pageBack();
    await tester.pumpAndSettle();

    // "Hoy" vuelve a esta semana.
    await tester.tap(find.text('Hoy'));
    await tester.pumpAndSettle();
    expect(find.text('Completado'), findsOneWidget);
  });

  testWidgets('Entrenamientos: "Registrar" no sale si el día tiene entreno '
      'del plan o uno hecho', (tester) async {
    // Hoy toca entreno del plan: no hay "Registrar".
    final planned = AppStore()
      ..user = profile()
      ..plan = planForToday();
    await pumpScreen(tester, planned, const WorkoutsScreen());
    expect(find.text('Registrar'), findsNothing);

    // Hoy es descanso, pero ya entrenó: tampoco.
    final trained = AppStore()
      ..user = profile()
      ..plan = restToday();
    trained.workouts.add(workoutOn(DateTime.now()));
    await pumpScreen(tester, trained, const WorkoutsScreen());
    expect(find.text('Completado'), findsOneWidget);
    expect(find.text('Registrar'), findsNothing);
  });

  testWidgets('Entrenamientos: "Registrar" guarda en el día elegido', (
    tester,
  ) async {
    // Hoy es descanso y no ha entrenado: sí hay "Registrar".
    final store = AppStore()
      ..user = profile()
      ..plan = restToday();
    await pumpScreen(tester, store, const WorkoutsScreen());

    // Elige el mismo día de la semana pasada, también de descanso.
    await tester.tap(find.text('‹ Semana anterior'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Registrar'));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final screen = tester.widget<LiveWorkoutScreen>(
      find.byType(LiveWorkoutScreen),
    );
    expect(screen.date, DateTime(now.year, now.month, now.day - 7));

    // Se quita la pantalla para que se cancele el Timer del cronómetro.
    await tester.pumpWidget(const SizedBox());
  });

  test('Completar un día pasado lo guarda con su fecha, no con la de hoy', () {
    final now = DateTime(2026, 12, 1, 18, 45); // martes
    final lastTuesday = DateTime(2026, 11, 24);

    // Día pasado: ese día, con la hora de ahora.
    expect(
      WorkoutDraft.savedDate(lastTuesday, now),
      DateTime(2026, 11, 24, 18, 45),
    );
    // Hoy o sin día: ahora.
    expect(WorkoutDraft.savedDate(DateTime(2026, 12, 1), now), now);
    expect(WorkoutDraft.savedDate(null, now), now);
    // Adelantar el entreno de un día futuro: se hace hoy, cuenta para hoy.
    expect(WorkoutDraft.savedDate(DateTime(2026, 12, 3), now), now);
  });

  test('Adelantar un entreno: cuenta hoy y sale completado su día', () {
    final now = DateTime(2026, 12, 1, 18, 45); // martes
    final thursday = DateTime(2026, 12, 3);

    // Solo se apunta el día del plan si es futuro.
    expect(WorkoutDraft.scheduledFor(thursday, now), thursday);
    expect(WorkoutDraft.scheduledFor(DateTime(2026, 12, 1), now), isNull);
    expect(WorkoutDraft.scheduledFor(DateTime(2026, 11, 24), now), isNull);
    expect(WorkoutDraft.scheduledFor(null, now), isNull);

    final base = workoutOn(now);
    final early = Workout(
      id: base.id,
      name: base.name,
      date: now,
      durationMin: base.durationMin,
      exercises: base.exercises,
      scheduledFor: thursday,
    );
    final store = AppStore()..user = profile();
    store.workouts.add(early);

    // El jueves sale completado; el martes (hoy) no.
    expect(store.doneWorkoutOn(thursday), isNotNull);
    expect(store.doneWorkoutOn(DateTime(2026, 12, 1)), isNull);

    // Se guarda y se lee igual en Firestore; los entrenos antiguos no lo
    // llevan y su día del plan es su fecha.
    final read = Workout.fromMap(early.id, early.toMap());
    expect(read.scheduledFor, thursday);
    expect(read.planDay, thursday);
    expect(base.planDay, now);
  });

  test('El título del día solo dice "Hoy" si es hoy', () {
    final today = DateTime(2026, 12, 1);
    expect(dayLabelFor(DateTime(2026, 12, 1), today), 'Hoy · Martes');
    expect(dayLabelFor(DateTime(2026, 11, 24), today), 'Martes · 24 nov');
  });

  test('El historial de un ejercicio lleva el nombre de la sesión', () {
    final store = AppStore()..user = profile();
    store.workouts.add(workoutOn(DateTime(2026, 11, 25)));

    final history = store.historyOf(bench.id);
    expect(history, hasLength(1));
    expect(history.first.sessionName, 'Sesión');
    expect(history.first.date, DateTime(2026, 11, 25));
  });

  testWidgets('Agua: el aviso solo sale al cumplir el objetivo', (
    tester,
  ) async {
    // 70 kg → objetivo de 2,5 L. Le falta un vaso.
    final store = AppStore()
      ..user = profile(weightKg: 70)
      ..waterMl = 2250;
    await pumpScreen(tester, store, const HomeScreen());

    await tester.tap(find.byTooltip('Añadir 250 ml'));
    await tester.pumpAndSettle();
    expect(find.text('¡Objetivo de agua cumplido!'), findsOneWidget);
    expect(find.text('Deshacer'), findsNothing);
    expect(find.text('2,5 / 2,5 L', findRichText: true), findsOneWidget);
  });

  testWidgets('Inicio cabe en un móvil estrecho (360 px)', (tester) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    final store = AppStore()
      ..user = profile()
      ..plan = planForToday();
    await tester.pumpWidget(
      SessionScope(
        store: store,
        child: MaterialApp(theme: AppTheme.dark(), home: const HomeScreen()),
      ),
    );
    // Si algo se saliera de su sitio, Flutter lanzaría un error de overflow.
    expect(tester.takeException(), isNull);
    expect(find.byTooltip('Añadir 250 ml'), findsOneWidget);
  });
}
