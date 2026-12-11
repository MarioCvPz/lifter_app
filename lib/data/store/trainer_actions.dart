part of 'app_store.dart';

/// Lado del entrenador: su código, solicitudes, clientes, plan y objetivos de cada cliente, notas y rutinas asignadas.
extension TrainerActions on AppStore {
  /// Asigna [routine] al día [dayNumber] del plan de [to] (1 = su primer
  /// día de entreno). Solo hay una rutina por día: si ya le había asignado
  /// otra a ese día, se borra en el mismo lote para no dejar restos.
  void assignRoutine(AppUser to, Routine routine, {required int dayNumber}) {
    final assignedRoutines = _db.collection('assignedRoutines');
    final batch = _db.batch();
    for (final old in assignedByMe) {
      if (old.userId == to.uid && old.dayNumber == dayNumber) {
        batch.delete(assignedRoutines.doc(old.id));
      }
    }
    final doc = assignedRoutines.doc();
    final assigned = AssignedRoutine(
      id: doc.id,
      routine: routine,
      trainerId: _uid,
      trainerName: user?.name ?? 'Entrenador',
      userId: to.uid,
      userName: to.profile.name,
      createdAt: DateTime.now(),
      dayNumber: dayNumber,
    );
    batch.set(doc, assigned.toMap());
    _save(batch.commit());
  }

  void deleteAssignedRoutine(String id) {
    assignedByMe.removeWhere((r) => r.id == id);
    _notify();
    _save(_db.collection('assignedRoutines').doc(id).delete());
  }

  // --- Entrenador: código, solicitudes y clientes ---

  /// Intentos para encontrar un código libre. Con mil millones de códigos
  /// posibles, casi siempre vale el primero.
  static const _codeAttempts = 5;

  /// Crea mi código si aún no tengo ninguno (al abrir "Mi código").
  Future<String?> ensureTrainerCode() async {
    if (user?.trainerCode != null) return null;
    return _newTrainerCode();
  }

  /// "Generar otro": el código anterior deja de valer. Los clientes ya
  /// vinculados no cambian, porque su vínculo no depende del código.
  Future<String?> regenerateTrainerCode() =>
      _newTrainerCode(old: user?.trainerCode);

  /// Crea un código nuevo y lo guarda en mi perfil, todo en un WriteBatch.
  /// Si el código ya es de otro, las reglas rechazan crearlo (sería
  /// modificar un documento ajeno) y se prueba con otro.
  Future<String?> _newTrainerCode({String? old}) async {
    final uid = _sessionUid;
    final profile = user;
    if (uid == null || profile == null) return 'No hay sesión.';
    if (!isTrainer) return 'Solo los entrenadores tienen código.';
    try {
      // Si el antiguo ya no existe, no se puede borrar (las reglas miran
      // de quién es); por eso se comprueba antes.
      final oldToDelete = old != null && (await _codeDoc(old).get()).exists
          ? old
          : null;
      for (var i = 0; i < _codeAttempts; i++) {
        final code = TrainerCode.generate();
        final batch = _db.batch()
          ..set(_codeDoc(code), {
            'trainerId': uid,
            'trainerName': profile.name,
            'createdAt': Timestamp.now(),
          })
          ..update(_userDoc(uid), {'trainerCode': code});
        if (oldToDelete != null) batch.delete(_codeDoc(oldToDelete));
        try {
          await batch.commit();
          profile.trainerCode = code;
          _notify();
          return null;
        } on FirebaseException catch (e) {
          if (e.code != 'permission-denied') rethrow;
        }
      }
      return 'No se pudo crear el código. Inténtalo de nuevo.';
    } on FirebaseException catch (e) {
      return 'No se pudo crear el código: ${e.message ?? e.code}';
    }
  }

  /// Acepta la solicitud de [clientId]: pasa a ser mi cliente.
  void acceptRequest(String clientId) {
    final index = trainerLinks.indexWhere((l) => l.clientId == clientId);
    if (index == -1) return;
    trainerLinks[index] = trainerLinks[index].accept();
    _notify();
    if (_sessionUid == null) return;
    _save(_linkDoc(clientId).update({'status': LinkStatus.accepted.name}));
  }

  /// Rechaza la solicitud de [clientId] o lo desvincula si ya era cliente.
  void removeClientLink(String clientId) {
    trainerLinks.removeWhere((l) => l.clientId == clientId);
    _notify();
    if (_sessionUid == null) return;
    _save(_linkDoc(clientId).delete());
  }

  /// Perfiles de mis clientes, ordenados por nombre. Se leen uno a uno:
  /// las reglas ya no dejan a un entrenador listar todos los usuarios.
  Future<List<AppUser>> fetchClients() async {
    final docs = await Future.wait([
      for (final id in myClientIds) _userDoc(id).get(),
    ]);
    final clients = [
      for (final d in docs)
        if (d.data() case final data?)
          AppUser(uid: d.id, profile: UserProfile.fromMap(data)),
    ];
    clients.sort(
      (a, b) =>
          a.profile.name.toLowerCase().compareTo(b.profile.name.toLowerCase()),
    );
    return clients;
  }

  /// Plan de un cliente, o null si aún no tiene.
  Future<TrainingPlan?> fetchPlanOf(String uid) async {
    final data = (await _planDoc(uid).get()).data();
    return data == null ? null : TrainingPlan.fromMap(data);
  }

  /// Objetivos que he puesto a un cliente (vacío si ninguno).
  Future<CoachSettings> fetchCoachSettingsOf(String uid) async {
    final data = (await _coachDoc(uid).get()).data();
    return data == null ? const CoachSettings() : CoachSettings.fromMap(data);
  }

  /// Guarda el plan de un cliente. Espera a Firestore para avisar si falla.
  Future<String?> saveClientPlan(String uid, TrainingPlan clientPlan) =>
      _trainerWrite(() => _planDoc(uid).set(clientPlan.toMap()));

  /// Guarda los objetivos de un cliente. Si todo vuelve al automático, se
  /// borra el documento. Devuelve el error, o null.
  Future<String?> saveClientCoachSettings(
    String uid,
    CoachSettings settings,
  ) async {
    final error = settings.validate();
    if (error != null) return error;
    return _trainerWrite(
      () => settings.isEmpty
          ? _coachDoc(uid).delete()
          : _coachDoc(uid).set(settings.toMap()),
    );
  }

  // --- Modo entrenador: lista de clientes y notas ---

  /// True si [clientOverviews] no es de los clientes que tengo ahora (por
  /// ejemplo, porque acabo de aceptar una solicitud) o aún no se ha cargado.
  bool get clientOverviewsOutdated {
    final loaded = _overviewsFor;
    final ids = myClientIds;
    return loaded == null ||
        loaded.length != ids.length ||
        !loaded.containsAll(ids);
  }

  /// Notas de mis clientes que aún no he leído (el globo de "Notas").
  int get unreadClientNotes =>
      clientOverviews.fold(0, (total, c) => total + c.unreadNotes);

  /// Carga los datos de la semana de cada cliente (ver [ClientOverview]).
  /// Se llama al abrir el modo entrenador y al tirar hacia abajo.
  Future<void> loadClientOverviews() async {
    if (_sessionUid == null) return; // en los tests no hay Firebase
    _overviewsFor = myClientIds;
    clientsLoading = true;
    clientsError = null;
    _notify();
    try {
      final today = DateTime.now();
      final clients = await fetchClients();
      clientOverviews = await Future.wait([
        for (final c in clients) _fetchOverview(c, today),
      ]);
    } on FirebaseException catch (e) {
      clientsError =
          'No se pudieron cargar tus clientes: ${e.message ?? e.code}';
    }
    clientsLoading = false;
    _notify();
  }

  /// Lee a la vez los datos de un cliente que necesita [ClientOverview].
  Future<ClientOverview> _fetchOverview(AppUser client, DateTime today) async {
    final doc = _userDoc(client.uid);
    Future<QuerySnapshot<Map<String, dynamic>>> since(
      String collection,
      DateTime from,
    ) => doc
        .collection(collection)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(from))
        .orderBy('date', descending: true)
        .get();

    final workoutsFrom = ClientOverview.workoutsFrom(today);
    final othersFrom = ClientOverview.othersFrom(today);
    // `.wait` lanza todas las lecturas a la vez y espera a que acaben
    // (como lanzar varios hilos en Java y esperarlos con join).
    final (plan, coach, workouts, nutrition, weights, steps, replies) = await (
      fetchPlanOf(client.uid),
      fetchCoachSettingsOf(client.uid),
      since('workouts', workoutsFrom),
      since('nutrition', othersFrom),
      since('weights', othersFrom),
      since('steps', othersFrom),
      _repliesOf(client.uid).get(),
    ).wait;
    return ClientOverview(
      user: client,
      today: today,
      plan: plan,
      coach: coach,
      workouts: [
        for (final d in workouts.docs) Workout.fromMap(d.id, d.data()),
      ],
      nutrition: [
        for (final d in nutrition.docs) NutritionEntry.fromMap(d.id, d.data()),
      ],
      weights: [for (final d in weights.docs) WeightEntry.fromMap(d.data())],
      steps: [for (final d in steps.docs) StepsEntry.fromMap(d.data())],
      replies: {
        for (final d in replies.docs) d.id: CoachReply.fromMap(d.data()),
      },
    );
  }

  /// Datos cargados de un cliente, o null si no está en la lista.
  ClientOverview? overviewOf(String clientId) {
    for (final c in clientOverviews) {
      if (c.uid == clientId) return c;
    }
    return null;
  }

  /// Pone [changed] en las respuestas del cliente [clientId] (en local).
  void _updateReplies(String clientId, List<CoachReply> changed) {
    clientOverviews = [
      for (final c in clientOverviews)
        c.uid == clientId ? c.withReplies(changed) : c,
    ];
    _notify();
  }

  /// Responde a una nota (y la marca como leída). El cliente ve la
  /// respuesta en el historial del ejercicio y en su tarjeta del entreno.
  /// Devuelve el error, o null.
  Future<String?> replyToNote(ClientNote note, String text) async {
    final error = CoachReply.validate(text);
    if (error != null) return error;
    final reply = _replyFor(note).copyWith(
      reply: text.trim(),
      readAt: note.reply?.readAt ?? DateTime.now(),
    );
    _updateReplies(note.clientId, [reply]);
    if (_sessionUid == null) return null; // en los tests no hay Firebase
    return _trainerWrite(
      () => _repliesOf(note.clientId).doc(reply.id).set(reply.toMap()),
    );
  }

  /// Marca como leídas todas las notas de un cliente (al abrir la pestaña
  /// Notas de su ficha). Se escriben todas en un lote.
  void markNotesRead(String clientId) {
    final unread = [
      for (final n in overviewOf(clientId)?.notes ?? const <ClientNote>[])
        if (!n.isRead) n,
    ];
    if (unread.isEmpty) return;
    final now = DateTime.now();
    final changed = [
      for (final n in unread) _replyFor(n).copyWith(readAt: now),
    ];
    _updateReplies(clientId, changed);
    if (_sessionUid == null) return;
    final batch = _db.batch();
    for (final r in changed) {
      batch.set(_repliesOf(clientId).doc(r.id), r.toMap());
    }
    _save(batch.commit());
  }

  /// La respuesta que ya tiene la nota o una nueva vacía.
  static CoachReply _replyFor(ClientNote note) =>
      note.reply ??
      CoachReply(
        workoutId: note.workoutId,
        exerciseIndex: note.exerciseIndex,
        exerciseId: note.exercise.id,
      );

  Future<String?> _trainerWrite(Future<void> Function() write) async {
    try {
      await write();
      return null;
    } on FirebaseException catch (e) {
      return 'No se pudo guardar: ${e.message ?? e.code}';
    }
  }

  /// Mis clientes: los vínculos que he aceptado.
  List<TrainerLink> get clientLinks => [
    for (final l in trainerLinks)
      if (l.isAccepted) l,
  ];

  /// Solicitudes que aún no he aceptado ni rechazado.
  List<TrainerLink> get pendingRequests => [
    for (final l in trainerLinks)
      if (l.isPending) l,
  ];

  /// Uids de mis clientes (vinculados). Antes eran "a quien asigné una
  /// rutina"; ahora hace falta que el cliente lo pida y yo lo acepte.
  Set<String> get myClientIds => {for (final l in clientLinks) l.clientId};
}
