/// Modelos de datos de la app: las clases que se guardan en Firestore y su
/// conversión (`toMap` / `fromMap`). Cada tema está en su archivo; este los
/// reúne, así que basta con importar `models/models.dart`.
library;

import 'package:cloud_firestore/cloud_firestore.dart';

part 'user.dart';
part 'catalog.dart';
part 'workout.dart';
part 'plan.dart';
part 'nutrition.dart';
part 'daily_log.dart';
part 'trainer.dart';
