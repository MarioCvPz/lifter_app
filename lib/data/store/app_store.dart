import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../models/models.dart';
import '../auth/auth_service.dart';
import '../catalog/catalog.dart';
import '../trainer/client_overview.dart';
import '../workouts/routine_generator.dart';
import '../trainer/trainer_link.dart';

part 'plan_and_workouts_actions.dart';
part 'nutrition_actions.dart';
part 'body_log_actions.dart';
part 'my_trainer_actions.dart';
part 'trainer_actions.dart';
part 'admin_actions.dart';
part 'preferences_actions.dart';

/// Estado de la app. La sesión va con Firebase Auth y los datos de cada
/// usuario se guardan en Firestore bajo `users/{uid}`:
///   - `users/{uid}`             → perfil
///   - `users/{uid}/workouts`    → entrenamientos
///   - `users/{uid}/routines`    → rutinas propias
///   - `users/{uid}/nutrition`   → registros de comidas
///   - `users/{uid}/plan/current` → plan de entrenamiento generado
///   - `users/{uid}/weights`, `users/{uid}/steps` → peso y pasos, un
///     documento por día ([dayKey])
///   - `users/{uid}/coach/settings` → objetivos que pone su entrenador
///   - `users/{uid}/coachReplies` → notas leídas y respondidas por su
///     entrenador ([CoachReply])
/// Entrenadores y clientes:
///   - `trainerCodes/{code}` → código de cada entrenador
///   - `trainerLinks/{clientId}` → solicitud o vínculo de cada cliente
/// El catálogo es común a todos y también está en Firestore:
///   - `exercises`, `foods`, `routineTemplates` (solo los admins lo editan)
/// Los datos calculados (rachas, macros…) están en progress/stats.dart.
///
/// Este archivo tiene el estado (las listas que ven las pantallas), la
/// sesión y la escucha de Firestore en tiempo real. Las acciones que
/// cambian los datos están repartidas por tema en los archivos `part` de
/// esta carpeta (`*_actions.dart`), como extensiones de [AppStore]: se
/// usan igual, por ejemplo `store.addNutrition(entry)`.
class AppStore extends ChangeNotifier {
  final AuthService auth = AuthService();

  /// True mientras se comprueba si hay una sesión guardada.
  bool loading = false;
  UserProfile? user;

  /// Hasta que es true, [user] es provisional y no se sabe si mostrar el
  /// cuestionario inicial.
  bool profileLoaded = false;

  final List<Routine> _myRoutines = [];
  final List<Workout> workouts = [];
  final List<NutritionEntry> nutritionLogs = [];

  final List<Exercise> exercises = [];
  final List<Food> foods = [];
  final List<Routine> templates = [];

  List<String> get muscleGroups =>
      {for (final e in exercises) e.muscleGroup}.toList()..sort();

  List<Routine> get routines => [...templates, ..._myRoutines];

  final List<AssignedRoutine> assignedToMe = [];

  final List<AssignedRoutine> assignedByMe = [];

  TrainingPlan? plan;

  /// En ml.
  int waterMl = 0;

  /// Registros de peso y de pasos, del más reciente al más antiguo.
  final List<WeightEntry> weights = [];
  final List<StepsEntry> steps = [];

  /// Mi vínculo con un entrenador (`trainerLinks/{miUid}`), o null si no
  /// tengo ni he enviado ninguna solicitud.
  TrainerLink? myTrainerLink;

  /// Objetivos que me ha puesto un entrenador, o null si no hay. Se siguen
  /// usando aunque me desvincule, hasta que pulse "Volver al automático".
  CoachSettings? coachSettings;

  /// Como entrenador: solicitudes y clientes (`trainerLinks` con mi uid).
  final List<TrainerLink> trainerLinks = [];

  /// Lo que mi entrenador ha hecho con mis notas (leídas y respuestas),
  /// por id de nota ([CoachReply.idFor]).
  final Map<String, CoachReply> coachReplies = {};

  /// Modo entrenador: datos de mis clientes para la lista "Mis clientes" y
  /// la pestaña Notas. No se escuchan en tiempo real (serían muchas
  /// lecturas): se cargan con [loadClientOverviews].
  List<ClientOverview> clientOverviews = [];
  bool clientsLoading = false;
  String? clientsError;

  /// Clientes con los que se cargó [clientOverviews], o null si aún no se
  /// ha cargado nada.
  Set<String>? _overviewsFor;

  /// Tema elegido (oscuro por defecto). Se guarda en el propio dispositivo
  /// con shared_preferences y no en Firestore, porque es una preferencia
  /// del dispositivo y así también se aplica en la pantalla de login.
  ThemeMode themeMode = ThemeMode.dark;

  /// Clave con la que se guarda el tema en shared_preferences.
  static const themeKey = 'themeMode';

  /// Modo que eligió un entrenador ("Usuario" o "Entrenador"). Se guarda
  /// en el dispositivo, como el tema, para arrancar en el último usado.
  bool _trainerModeChosen = false;

  /// Clave con la que se guarda el modo en shared_preferences.
  static const trainerModeKey = 'trainerMode';

  String? get currentUid => _auth.currentUser?.uid;

  /// Día en que se creó la cuenta, o null si no se sabe (por ejemplo, en
  /// los tests, que no usan Firebase). Limita hasta dónde se puede ir
  /// hacia atrás en la pestaña Progreso.
  DateTime? get accountCreatedAt =>
      Firebase.apps.isEmpty ? null : _auth.currentUser?.metadata.creationTime;

  /// Foto de la cuenta de Google, si entró con Google.
  String? get photoUrl => _auth.currentUser?.photoURL;
  UserRole get role => user?.role ?? UserRole.user;
  bool get isAdmin => role == UserRole.admin;
  bool get isTrainer => role == UserRole.trainer || role == UserRole.admin;

  /// True si la app está en modo entrenador. Quien no es entrenador (o
  /// deja de serlo) siempre está en modo usuario, aunque lo tenga guardado.
  bool get inTrainerMode => isTrainer && _trainerModeChosen;

  StreamSubscription<User?>? _authSub;
  final List<StreamSubscription<Object?>> _dataSubs = [];

  /// Escuchas que solo tienen los entrenadores.
  final List<StreamSubscription<Object?>> _trainerSubs = [];

  FirebaseAuth get _auth => FirebaseAuth.instance;
  FirebaseFirestore get _db => FirebaseFirestore.instance;

  /// Se llama una vez al arrancar (los tests no lo llaman).
  void start() {
    loading = true;
    _authSub = _auth.authStateChanges().listen(_onAuthChanged);
  }

  void _onAuthChanged(User? fbUser) {
    _cancelDataSubs();
    workouts.clear();
    nutritionLogs.clear();
    _myRoutines.clear();
    assignedToMe.clear();
    assignedByMe.clear();
    exercises.clear();
    foods.clear();
    templates.clear();
    waterMl = 0;
    weights.clear();
    steps.clear();
    myTrainerLink = null;
    coachSettings = null;
    trainerLinks.clear();
    coachReplies.clear();
    clientOverviews = [];
    clientsError = null;
    _overviewsFor = null;
    plan = null;
    profileLoaded = false;

    if (fbUser == null) {
      user = null;
    } else {
      // Perfil provisional hasta que llegue el documento de Firestore.
      user = AuthService.defaultProfile(fbUser);
      _listenUserData(fbUser.uid);
    }
    loading = false;
    notifyListeners();
  }

  void _listenUserData(String uid) {
    final userDoc = _userDoc(uid);
    _dataSubs.addAll([
      _db
          .collection(CatalogCollections.exercises)
          .orderBy('name')
          .snapshots()
          .listen((snap) {
            exercises
              ..clear()
              ..addAll(
                snap.docs.map(
                  (d) => Exercise.fromMap({...d.data(), 'id': d.id}),
                ),
              );
            notifyListeners();
          }, onError: _onError),
      _db
          .collection(CatalogCollections.foods)
          .orderBy('name')
          .snapshots()
          .listen((snap) {
            foods
              ..clear()
              ..addAll(
                snap.docs.map((d) => Food.fromMap({...d.data(), 'id': d.id})),
              );
            notifyListeners();
          }, onError: _onError),
      _db
          .collection(CatalogCollections.templates)
          .orderBy('name')
          .snapshots()
          .listen((snap) {
            templates
              ..clear()
              ..addAll(
                snap.docs.map(
                  (d) => Routine.fromMap(d.id, d.data(), isTemplate: true),
                ),
              );
            notifyListeners();
          }, onError: _onError),
      // includeMetadataChanges: también avisa cuando el servidor confirma
      // lo que antes solo venía de la caché local.
      userDoc.snapshots(includeMetadataChanges: true).listen((snap) {
        final data = snap.data();
        if (data == null) {
          // Sin documento. Si lo dice la caché, aún no lo sabemos seguro;
          // si lo dice el servidor, es una cuenta recién creada y se sigue
          // con el perfil provisional.
          if (snap.metadata.isFromCache) return;
          profileLoaded = true;
          notifyListeners();
          return;
        }
        user = UserProfile.fromMap(data);
        profileLoaded = true;
        // El rol puede cambiar en cualquier momento (lo cambia un admin).
        _updateTrainerSub(uid);
        notifyListeners();
      }, onError: _onError),
      _planDoc(uid).snapshots().listen((snap) {
        final data = snap.data();
        plan = data == null ? null : TrainingPlan.fromMap(data);
        notifyListeners();
      }, onError: _onError),
      _waterDoc(uid, DateTime.now()).snapshots().listen((snap) {
        waterMl = (snap.data()?['ml'] as num?)?.toInt() ?? 0;
        notifyListeners();
      }, onError: _onError),
      _db
          .collection('assignedRoutines')
          .where('userId', isEqualTo: uid)
          .snapshots()
          .listen((snap) {
            assignedToMe
              ..clear()
              ..addAll(
                snap.docs.map((d) => AssignedRoutine.fromMap(d.id, d.data())),
              )
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            notifyListeners();
          }, onError: _onError),
      userDoc
          .collection('workouts')
          .orderBy('date', descending: true)
          .snapshots()
          .listen((snap) {
            workouts
              ..clear()
              ..addAll(snap.docs.map((d) => Workout.fromMap(d.id, d.data())));
            notifyListeners();
          }, onError: _onError),
      userDoc
          .collection('routines')
          .orderBy('createdAt', descending: true)
          .snapshots()
          .listen((snap) {
            _myRoutines
              ..clear()
              ..addAll(snap.docs.map((d) => Routine.fromMap(d.id, d.data())));
            notifyListeners();
          }, onError: _onError),
      userDoc
          .collection('weights')
          .orderBy('date', descending: true)
          .snapshots()
          .listen((snap) {
            weights
              ..clear()
              ..addAll(snap.docs.map((d) => WeightEntry.fromMap(d.data())));
            notifyListeners();
          }, onError: _onError),
      userDoc
          .collection('steps')
          .orderBy('date', descending: true)
          .snapshots()
          .listen((snap) {
            steps
              ..clear()
              ..addAll(snap.docs.map((d) => StepsEntry.fromMap(d.data())));
            notifyListeners();
          }, onError: _onError),
      _linkDoc(uid).snapshots().listen((snap) {
        final data = snap.data();
        myTrainerLink = data == null ? null : TrainerLink.fromMap(data);
        notifyListeners();
      }, onError: _onError),
      _coachDoc(uid).snapshots().listen((snap) {
        final data = snap.data();
        coachSettings = data == null ? null : CoachSettings.fromMap(data);
        notifyListeners();
      }, onError: _onError),
      _repliesOf(uid).snapshots().listen((snap) {
        coachReplies
          ..clear()
          ..addEntries(
            snap.docs.map((d) => MapEntry(d.id, CoachReply.fromMap(d.data()))),
          );
        notifyListeners();
      }, onError: _onError),
      userDoc
          .collection('nutrition')
          .orderBy('date', descending: true)
          .snapshots()
          .listen((snap) {
            nutritionLogs
              ..clear()
              ..addAll(
                snap.docs.map((d) => NutritionEntry.fromMap(d.id, d.data())),
              );
            notifyListeners();
          }, onError: _onError),
    ]);
  }

  /// Escucha mis rutinas asignadas y mis solicitudes y clientes solo
  /// mientras sea entrenador (el rol puede cambiar en cualquier momento).
  void _updateTrainerSub(String uid) {
    if (!isTrainer) {
      _cancelTrainerSubs();
      assignedByMe.clear();
      trainerLinks.clear();
      return;
    }
    if (_trainerSubs.isNotEmpty) return;
    _trainerSubs.addAll([
      _db
          .collection('assignedRoutines')
          .where('trainerId', isEqualTo: uid)
          .snapshots()
          .listen((snap) {
            assignedByMe
              ..clear()
              ..addAll(
                snap.docs.map((d) => AssignedRoutine.fromMap(d.id, d.data())),
              )
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            notifyListeners();
          }, onError: _onError),
      _db
          .collection('trainerLinks')
          .where('trainerId', isEqualTo: uid)
          .snapshots()
          .listen((snap) {
            trainerLinks
              ..clear()
              ..addAll(snap.docs.map((d) => TrainerLink.fromMap(d.data())))
              ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
            notifyListeners();
          }, onError: _onError),
    ]);
  }

  void _cancelTrainerSubs() {
    for (final sub in _trainerSubs) {
      sub.cancel();
    }
    _trainerSubs.clear();
  }

  void _cancelDataSubs() {
    for (final sub in _dataSubs) {
      sub.cancel();
    }
    _dataSubs.clear();
    _cancelTrainerSubs();
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _cancelDataSubs();
    super.dispose();
  }

  DocumentReference<Map<String, dynamic>> _waterDoc(String uid, DateTime day) =>
      _userDoc(uid).collection('water').doc(dayKey(day));

  DocumentReference<Map<String, dynamic>> _linkDoc(String clientId) =>
      _db.collection('trainerLinks').doc(clientId);

  DocumentReference<Map<String, dynamic>> _codeDoc(String code) =>
      _db.collection('trainerCodes').doc(code);

  DocumentReference<Map<String, dynamic>> _coachDoc(String uid) =>
      _userDoc(uid).collection('coach').doc('settings');

  CollectionReference<Map<String, dynamic>> _repliesOf(String uid) =>
      _userDoc(uid).collection('coachReplies');

  DocumentReference<Map<String, dynamic>> _planDoc(String uid) =>
      _userDoc(uid).collection('plan').doc('current');

  String get _uid => _auth.currentUser!.uid;

  /// También es null en los tests, sin Firebase.
  String? get _sessionUid =>
      Firebase.apps.isEmpty ? null : _auth.currentUser?.uid;

  DocumentReference<Map<String, dynamic>> _userDoc(String uid) {
    return _db.collection('users').doc(uid);
  }

  /// Avisa a las pantallas de que el estado ha cambiado. Lo usan las
  /// extensiones de store/, que no pueden llamar a notifyListeners.
  void _notify() => notifyListeners();

  void _save(Future<void> write) {
    unawaited(write.catchError(_onError));
  }

  void _onError(Object error) {
    debugPrint('Firestore: $error');
  }
}

class SessionScope extends InheritedNotifier<AppStore> {
  const SessionScope({super.key, required AppStore store, required super.child})
    : super(notifier: store);

  static AppStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<SessionScope>();
    assert(scope != null, 'SessionScope no encontrado');
    return scope!.notifier!;
  }
}
