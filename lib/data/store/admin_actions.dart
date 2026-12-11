part of 'app_store.dart';

/// Admin: usuarios y roles, catálogo común y lecturas para los paneles de entrenador y admin.
extension AdminActions on AppStore {
  // --- Entrenadores y admins ---

  /// Solo entrenadores y admins (lo exigen las reglas de Firestore).
  Future<List<AppUser>> fetchUsers() async {
    final snap = await _db.collection('users').get();
    final users = [
      for (final d in snap.docs)
        AppUser(uid: d.id, profile: UserProfile.fromMap(d.data())),
    ];
    users.sort(
      (a, b) =>
          a.profile.name.toLowerCase().compareTo(b.profile.name.toLowerCase()),
    );
    return users;
  }

  /// Solo admins (lo exigen las reglas).
  Future<String?> setRole(String uid, UserRole role) async {
    if (!isAdmin) return 'Solo un admin puede cambiar roles.';
    if (!UserRole.assignable.contains(role)) {
      return 'El rol de admin no se puede dar desde la app.';
    }
    if (uid == _uid) return 'No puedes cambiar tu propio rol.';
    try {
      await _userDoc(uid).update({'role': role.name});
      return null;
    } on FirebaseException catch (e) {
      return 'No se pudo cambiar el rol: ${e.message ?? e.code}';
    }
  }

  // --- Catálogo (solo admins; lo comprueban las reglas) ---

  bool get catalogEmpty =>
      exercises.isEmpty && foods.isEmpty && templates.isEmpty;

  CollectionReference<Map<String, dynamic>> _catalog(String name) =>
      _db.collection(name);

  /// Sube assets/seed/catalog.json. Sobrescribe los documentos con el mismo id.
  Future<String?> seedCatalog() async {
    if (!isAdmin) return 'Solo un admin puede cargar el catálogo.';
    try {
      final seed = await CatalogSeed.load();
      final batch = _db.batch();
      for (final e in seed.exercises) {
        batch.set(_catalog(CatalogCollections.exercises).doc(e.id), e.toMap());
      }
      for (final f in seed.foods) {
        batch.set(_catalog(CatalogCollections.foods).doc(f.id), f.toMap());
      }
      for (final t in seed.templates) {
        batch.set(_catalog(CatalogCollections.templates).doc(t.id), t.toMap());
      }
      await batch.commit();
      return null;
    } on FirebaseException catch (e) {
      return 'No se pudo cargar el catálogo: ${e.message ?? e.code}';
    }
  }

  /// Plantillas del archivo que aún no están en Firestore.
  List<Routine> missingSeedTemplates(CatalogSeed seed) {
    final existing = {for (final t in templates) t.id};
    return [
      for (final t in seed.templates)
        if (!existing.contains(t.id)) t,
    ];
  }

  /// Sube los ejercicios del archivo, actualiza sus copias en las plantillas
  /// y crea las plantillas que faltan. No toca los alimentos.
  Future<String?> updateExercisesFromSeed([CatalogSeed? seed]) async {
    if (!isAdmin) return 'Solo un admin puede actualizar los ejercicios.';
    try {
      final data = seed ?? await CatalogSeed.load();
      final byId = {for (final e in data.exercises) e.id: e};
      // En un WriteBatch: todo o nada (máximo 500 operaciones).
      final batch = _db.batch();
      for (final e in data.exercises) {
        batch.set(_catalog(CatalogCollections.exercises).doc(e.id), e.toMap());
      }
      for (final t in templates) {
        if (!t.exercises.any((e) => byId.containsKey(e.id))) continue;
        batch.update(_catalog(CatalogCollections.templates).doc(t.id), {
          'exercises': [for (final e in t.exercises) (byId[e.id] ?? e).toMap()],
        });
      }
      for (final t in missingSeedTemplates(data)) {
        batch.set(_catalog(CatalogCollections.templates).doc(t.id), t.toMap());
      }
      await batch.commit();
      return null;
    } on FirebaseException catch (e) {
      return 'No se pudieron actualizar los ejercicios: ${e.message ?? e.code}';
    }
  }

  /// Ids que tenían antes los alimentos del archivo (f1, f2…). Ahora el id
  /// es el nombre (pechuga_de_pollo); los antiguos se borran al actualizar.
  static final _legacySeedFoodId = RegExp(r'^f\d+$');

  /// Alimentos de Firestore con un id antiguo del archivo que ya no está en
  /// [seed]. Los creados a mano tienen un id aleatorio y nunca entran.
  List<Food> legacySeedFoods(CatalogSeed seed) {
    final seedIds = {for (final f in seed.foods) f.id};
    return [
      for (final f in foods)
        if (_legacySeedFoodId.hasMatch(f.id) && !seedIds.contains(f.id)) f,
    ];
  }

  /// Sube a Firestore los alimentos de assets/seed/catalog.json: crea los
  /// nuevos, sobrescribe los que tienen el mismo id y borra los que aún
  /// tienen un id antiguo ([legacySeedFoods]). Los alimentos que el admin
  /// haya creado a mano no se tocan, ni tampoco los ejercicios ni las
  /// plantillas. Devuelve el mensaje de error, o null.
  Future<String?> updateFoodsFromSeed([CatalogSeed? seed]) async {
    if (!isAdmin) return 'Solo un admin puede actualizar los alimentos.';
    try {
      final data = seed ?? await CatalogSeed.load();
      // Un WriteBatch admite 500 operaciones: 120 altas y, como mucho, 120
      // bajas. Todo o nada, así nunca quedan duplicados a medias.
      final batch = _db.batch();
      for (final f in data.foods) {
        batch.set(_catalog(CatalogCollections.foods).doc(f.id), f.toMap());
      }
      for (final f in legacySeedFoods(data)) {
        batch.delete(_catalog(CatalogCollections.foods).doc(f.id));
      }
      await batch.commit();
      return null;
    } on FirebaseException catch (e) {
      return 'No se pudieron actualizar los alimentos: ${e.message ?? e.code}';
    }
  }

  /// Id nuevo para un documento del catálogo.
  String newCatalogId(String collection) => _catalog(collection).doc().id;

  /// Las plantillas guardan copias de sus ejercicios: también se actualizan.
  Future<String?> saveExercise(Exercise exercise) {
    final batch = _db.batch();
    batch.set(
      _catalog(CatalogCollections.exercises).doc(exercise.id),
      exercise.toMap(),
    );
    for (final t in templates.where((t) => t.exercises.contains(exercise))) {
      batch.update(_catalog(CatalogCollections.templates).doc(t.id), {
        'exercises': [
          for (final e in t.exercises) (e == exercise ? exercise : e).toMap(),
        ],
      });
    }
    return _catalogWrite(batch.commit);
  }

  Future<String?> deleteExercise(Exercise exercise) async {
    final usedIn = templates.where((t) => t.exercises.contains(exercise));
    if (usedIn.isNotEmpty) {
      return 'Está en la plantilla "${usedIn.first.name}". '
          'Quítalo de ahí antes de borrarlo.';
    }
    return _catalogWrite(
      () => _catalog(CatalogCollections.exercises).doc(exercise.id).delete(),
    );
  }

  Future<String?> saveFood(Food food) => _catalogWrite(
    () => _catalog(CatalogCollections.foods).doc(food.id).set(food.toMap()),
  );

  Future<String?> deleteFood(String id) =>
      _catalogWrite(() => _catalog(CatalogCollections.foods).doc(id).delete());

  Future<String?> saveTemplate(Routine template) => _catalogWrite(
    () => _catalog(
      CatalogCollections.templates,
    ).doc(template.id).set(template.toMap()),
  );

  Future<String?> deleteTemplate(String id) => _catalogWrite(
    () => _catalog(CatalogCollections.templates).doc(id).delete(),
  );

  Future<String?> _catalogWrite(Future<void> Function() write) async {
    if (!isAdmin) return 'Solo un admin puede editar el catálogo.';
    try {
      await write();
      return null;
    } on FirebaseException catch (e) {
      return 'No se pudo guardar: ${e.message ?? e.code}';
    }
  }

  // --- Lecturas para los paneles de entrenador y admin ---

  /// Entrenos de otro usuario. Las reglas lo permiten a su entrenador y a
  /// los admins.
  Future<List<Workout>> fetchWorkoutsOf(String uid) async {
    final snap = await _userDoc(
      uid,
    ).collection('workouts').orderBy('date', descending: true).get();
    return [for (final d in snap.docs) Workout.fromMap(d.id, d.data())];
  }

  Future<Map<String, List<Workout>>> fetchAllWorkouts() async {
    final snap = await _db.collectionGroup('workouts').get();
    final byUser = <String, List<Workout>>{};
    for (final d in snap.docs) {
      final uid = d.reference.parent.parent?.id;
      if (uid == null) continue;
      (byUser[uid] ??= []).add(Workout.fromMap(d.id, d.data()));
    }
    return byUser;
  }
}
