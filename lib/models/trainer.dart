part of 'models.dart';

// Relación entrenador–cliente: vínculo (`trainerLinks`), objetivos que
// pone el entrenador (`coach/settings`) y sus respuestas (`coachReplies`).

/// Estado de una solicitud de entrenador. "Sin entrenador" no se guarda:
/// es que no existe el documento `trainerLinks/{clientId}`.
enum LinkStatus {
  pending('Pendiente'),
  accepted('Vinculado');

  const LinkStatus(this.label);
  final String label;

  static LinkStatus fromName(String? name) {
    return LinkStatus.values.firstWhere(
      (s) => s.name == name,
      orElse: () => LinkStatus.pending,
    );
  }
}

/// Vínculo entre un cliente y su entrenador (`trainerLinks/{clientId}`).
/// El id del documento es el uid del cliente, así que solo puede tener uno.
/// Es inmutable: aceptar devuelve un vínculo nuevo.
class TrainerLink {
  const TrainerLink({
    required this.clientId,
    required this.clientName,
    required this.trainerId,
    required this.trainerName,
    required this.code,
    required this.status,
    required this.createdAt,
  });

  final String clientId;
  final String clientName;
  final String trainerId;
  final String trainerName;

  /// Código con el que se envió la solicitud.
  final String code;
  final LinkStatus status;
  final DateTime createdAt;

  bool get isPending => status == LinkStatus.pending;
  bool get isAccepted => status == LinkStatus.accepted;

  /// El mismo vínculo, ya aceptado por el entrenador.
  TrainerLink accept() => TrainerLink(
    clientId: clientId,
    clientName: clientName,
    trainerId: trainerId,
    trainerName: trainerName,
    code: code,
    status: LinkStatus.accepted,
    createdAt: createdAt,
  );

  factory TrainerLink.fromMap(Map<String, dynamic> m) => TrainerLink(
    clientId: m['clientId'] as String? ?? '',
    clientName: m['clientName'] as String? ?? '',
    trainerId: m['trainerId'] as String? ?? '',
    trainerName: m['trainerName'] as String? ?? 'Entrenador',
    code: m['code'] as String? ?? '',
    status: LinkStatus.fromName(m['status'] as String?),
    createdAt: (m['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
  );

  Map<String, dynamic> toMap() => {
    'clientId': clientId,
    'clientName': clientName,
    'trainerId': trainerId,
    'trainerName': trainerName,
    'code': code,
    'status': status.name,
    'createdAt': Timestamp.fromDate(createdAt),
  };
}

/// Objetivos que el entrenador pone a su cliente
/// (`users/{clientId}/coach/settings`): calorías y pasos. Un campo null
/// significa "usa el cálculo automático". Los macros (proteína, grasa e
/// hidratos) no los fija el entrenador: la app los reparte a partir de las
/// calorías, igual que en el cálculo automático.
class CoachSettings {
  const CoachSettings({this.kcalTarget, this.stepsGoal});

  static const minKcal = 1000;

  /// Más no es saludable.
  static const maxKcal = 5000;

  final int? kcalTarget;
  final int? stepsGoal;

  /// True si no ajusta nada (todo automático).
  bool get isEmpty => kcalTarget == null && stepsGoal == null;

  /// True si cambia las calorías.
  bool get adjustsNutrition => kcalTarget != null;

  /// Mensaje de error si algún valor está fuera de rango, o null. Los null
  /// (automático) siempre valen.
  String? validate() {
    final kcal = kcalTarget;
    if (kcal != null && (kcal < minKcal || kcal > maxKcal)) {
      return 'Las calorías tienen que estar entre 1.000 y 5.000 kcal.';
    }
    final steps = stepsGoal;
    return steps == null ? null : UserProfile.validateStepsGoal(steps);
  }

  /// Si un documento antiguo trae otros campos (como `proteinTarget`), se
  /// ignoran.
  factory CoachSettings.fromMap(Map<String, dynamic> m) => CoachSettings(
    kcalTarget: (m['kcalTarget'] as num?)?.toInt(),
    stepsGoal: (m['stepsGoal'] as num?)?.toInt(),
  );

  Map<String, dynamic> toMap() => {
    'kcalTarget': kcalTarget,
    'stepsGoal': stepsGoal,
    'updatedAt': Timestamp.now(),
  };
}

/// Lo que el entrenador hace con una nota (comentario) que su cliente dejó
/// en un ejercicio: marcarla como leída y, si quiere, responderla. Se
/// guarda en `users/{clientId}/coachReplies/{id}`, un documento por nota,
/// con el id de [idFor]. Así el cliente lee sus respuestas con una sola
/// escucha y el entrenador sabe qué notas no ha leído (las que no tienen
/// documento o tienen [readAt] a null).
class CoachReply {
  const CoachReply({
    required this.workoutId,
    required this.exerciseIndex,
    required this.exerciseId,
    this.reply,
    this.readAt,
  });

  /// Texto máximo de una respuesta.
  static const maxLength = 300;

  final String workoutId;

  /// Posición del ejercicio dentro del entreno (los entrenos guardados no
  /// cambian, así que identifica el ejercicio aunque se repita).
  final int exerciseIndex;
  final String exerciseId;

  /// Respuesta del entrenador, o null si solo la ha leído.
  final String? reply;

  /// Cuándo la leyó el entrenador, o null si aún no.
  final DateTime? readAt;

  String get id => idFor(workoutId, exerciseIndex);
  bool get isRead => readAt != null;

  /// Id del documento de la nota del ejercicio [exerciseIndex] del entreno
  /// [workoutId], por ejemplo "abc123_2".
  static String idFor(String workoutId, int exerciseIndex) =>
      '${workoutId}_$exerciseIndex';

  /// Mensaje de error si la respuesta no es válida, o null si lo es.
  static String? validate(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return 'Escribe una respuesta.';
    if (trimmed.length > maxLength) {
      return 'Como mucho $maxLength caracteres.';
    }
    return null;
  }

  CoachReply copyWith({String? reply, DateTime? readAt}) => CoachReply(
    workoutId: workoutId,
    exerciseIndex: exerciseIndex,
    exerciseId: exerciseId,
    reply: reply ?? this.reply,
    readAt: readAt ?? this.readAt,
  );

  factory CoachReply.fromMap(Map<String, dynamic> m) => CoachReply(
    workoutId: m['workoutId'] as String? ?? '',
    exerciseIndex: (m['exerciseIndex'] as num?)?.toInt() ?? 0,
    exerciseId: m['exerciseId'] as String? ?? '',
    reply: m['reply'] as String?,
    readAt: (m['readAt'] as Timestamp?)?.toDate(),
  );

  Map<String, dynamic> toMap() => {
    'workoutId': workoutId,
    'exerciseIndex': exerciseIndex,
    'exerciseId': exerciseId,
    'reply': ?reply,
    if (readAt case final read?) 'readAt': Timestamp.fromDate(read),
    'updatedAt': Timestamp.now(),
  };
}
