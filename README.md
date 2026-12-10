<p align="center">
  <img src="assets/icon/icon.png" width="120" alt="Icono de LiFTeR+">
</p>

# LiFTeR+ 🏋️

![Flutter](https://img.shields.io/badge/Flutter-3.41-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-3.11-0175C2?logo=dart&logoColor=white)
![Firebase](https://img.shields.io/badge/Firebase-Auth%20%7C%20Firestore-FFCA28?logo=firebase&logoColor=black)
![Android](https://img.shields.io/badge/Android-disponible-3DDC84?logo=android&logoColor=white)
![Web](https://img.shields.io/badge/Web-disponible-4285F4?logo=googlechrome&logoColor=white)

LiFTeR+ es una app para entrenar con un plan hecho a tu medida, registrar los entrenos en directo y controlar la nutrición. Hay tres roles: **usuarios**, **entrenadores** (asignan rutinas y siguen a sus usuarios) y **administradores** (gestionan roles y catálogo). Está hecha con Flutter, usa Firebase como backend y la interfaz va en español con tema oscuro.

## Descargar

<p align="center">
  <a href="https://github.com/MarioCvPz/lifter_app/releases/latest/download/LiFTeR.apk"><img src="https://img.shields.io/badge/Descargar_APK-Android-3DDC84?style=for-the-badge&logo=android&logoColor=white" alt="Descargar APK para Android"></a>
  <a href="https://lifter-63e9e.web.app"><img src="https://img.shields.io/badge/Abrir_versión_web-Navegador-4285F4?style=for-the-badge&logo=googlechrome&logoColor=white" alt="Abrir la versión web"></a>
</p>

- **Android:** descarga [`LiFTeR.apk`](https://github.com/MarioCvPz/lifter_app/releases/latest/download/LiFTeR.apk) desde el móvil, ábrelo y pulsa **Instalar**. Necesita Android 7.0 o superior. Como la app no está en Google Play, Android pedirá permiso para instalar apps de origen desconocido.
- **Web:** abre [lifter-63e9e.web.app](https://lifter-63e9e.web.app) en cualquier navegador, sin instalar nada.

Todas las versiones están en [Releases](https://github.com/MarioCvPz/lifter_app/releases).

## Funcionalidades

- **Login:** con correo y contraseña o con Google, y recuperación de contraseña.
- **Cuestionario inicial:** 8 preguntas (datos personales y físicos, objetivo, actividad diaria, experiencia, días y minutos disponibles, lugar y material, lesiones). Al terminar enseña **"Tu plan"** antes de guardarlo.
- **Plan de entrenamiento automático:** el generador reparte los tipos de día (Full body, Torso/Pierna, Empuje/Tirón/Pierna…) en los días elegidos y elige ejercicios según material, nivel y lesiones, con series, repeticiones y descanso según el objetivo. Si el usuario cambia sus ajustes, el plan se actualiza **respetando los ejercicios que había añadido o quitado**, y le avisa de lo que ha cambiado.
- **Inicio:** racha, semana de lunes a domingo con los días de entreno, calorías y agua de hoy, y el entreno del día seleccionado.
- **Entrenamiento en directo:** cronómetro, series con pista de lo que hizo la última vez, temporizador de descanso automático, comentarios por ejercicio, y añadir, sustituir (con sugerencias del mismo patrón de movimiento), reordenar o quitar ejercicios. Al terminar se puede guardar el cambio en el plan o en la rutina.
- **Rutinas:** plantillas, rutinas propias y rutinas asignadas por el entrenador, con buscador y filtros por grupo muscular y nivel.
- **Nutrición:** registro de comidas por gramos con calorías y macros frente a un objetivo calculado (fórmula de Mifflin-St Jeor, actividad y objetivo).
- **Perfil:** datos, ajustes de entrenamiento, estadísticas, gráfica semanal e insignias.
- **Entrenador:** asigna rutinas, ve la ficha de cada usuario (sesiones, cumplimiento, volumen, ejercicios y comentarios) y exporta informes en Excel (tablas) y PDF (gráficas).
- **Admin:** resumen global de la app, cambio de roles (usuario ↔ entrenador) y gestión del catálogo (alimentos, ejercicios y plantillas).
- **Ayuda:** cada pantalla tiene un botón ⓘ que explica cómo funciona.

## Cómo ejecutarlo

Requisitos: [Flutter](https://docs.flutter.dev/get-started/install) 3.41 o superior (Dart 3.11) y, para Android, un emulador o un móvil con depuración USB.

```bash
flutter pub get              # Descargar dependencias
flutter run -d chrome        # Versión web
flutter run                  # Android (con el móvil o emulador conectado)
flutter test                 # Tests
flutter build apk --release  # Generar el APK
```

La configuración de Firebase ya está incluida (`lib/firebase_options.dart` para web y `android/app/google-services.json` para Android), así que no hace falta crear un proyecto propio.

Para probar la app basta con crear una cuenta desde la pantalla de login; empieza con el rol de usuario.

## Tecnologías

| Tecnología | Uso |
|---|---|
| Flutter / Dart | Aplicación para Android y web |
| `firebase_auth` + `google_sign_in` | Autenticación (correo y Google) |
| `cloud_firestore` | Base de datos en tiempo real |
| `excel`, `pdf`, `file_saver` | Informes del entrenador |
| Plus Jakarta Sans | Tipografía (en `assets/fonts`) |

El estado se gestiona con `ChangeNotifier` + `InheritedNotifier` de Flutter, sin paquetes externos.

## Estructura del código

```
lib/
├── main.dart              # Inicializa Firebase y lanza la app
├── app.dart               # MaterialApp: tema, idioma y elección entre login, cuestionario y app
├── firebase_options.dart  # Configuración de Firebase para web
├── models/
│   └── models.dart        # Modelos (Exercise, Workout, Routine, UserProfile, TrainingPlan…)
├── data/
│   ├── app_store.dart          # Estado global + lectura/escritura en Firestore
│   ├── auth_service.dart       # Login, registro, Google y logout
│   ├── routine_generator.dart  # Genera y actualiza el plan de entrenamiento
│   ├── workout_draft.dart      # Lógica del entrenamiento en directo
│   ├── nutrition_calculator.dart # Calorías y macros objetivo
│   ├── stats.dart              # Rachas, volumen, agua, entreno de hoy…
│   ├── achievements.dart       # Insignias
│   ├── client_report.dart      # Estadísticas de un usuario para el entrenador
│   ├── report_export.dart      # Informes en Excel y PDF
│   └── catalog.dart            # Carga inicial del catálogo desde assets/seed
├── screens/
│   ├── auth/              # Login y registro
│   ├── onboarding/        # Cuestionario inicial y "Tu plan"
│   ├── shell/             # Barra de navegación inferior
│   ├── home/              # Inicio
│   ├── workouts/          # Historial, vista previa y entrenamiento en directo
│   ├── routines/          # Rutinas y plantillas
│   ├── nutrition/         # Comidas y macros
│   ├── profile/           # Perfil, edición y ajustes de entrenamiento
│   ├── trainer/           # Panel del entrenador
│   └── admin/             # Panel de administración
├── theme/
│   └── app_theme.dart     # Tema oscuro
└── widgets/               # Componentes reutilizables (marca, ayuda contextual)
```

**Flujo de datos:** las pantallas nunca acceden a Firebase directamente. Leen el estado con `SessionScope.of(context)` y llaman a sus métodos, por ejemplo `addWorkout`. `AppStore` escucha Firestore en tiempo real (`snapshots()`) y llama a `notifyListeners()`, lo que hace que la interfaz se redibuje sola. La lógica (generador, entrenamiento en directo, nutrición, estadísticas) está en Dart puro, sin Flutter ni Firebase, y por eso se prueba con tests normales.

## Base de datos (Cloud Firestore)

```
users/{uid}                      # Perfil del usuario
│   name, surname, username, email, sex, birthDate, heightCm, weightKg,
│   goal, activityLevel, experience, daysPerWeek, trainingDays,
│   sessionMinutes, trainingPlace, equipment, injuries,
│   onboardingCompleted,
│   role                         # "user" | "trainer" | "admin" (ver Roles)
│
├── plan/current                 # Plan de entrenamiento generado
│     generatedAt, days: [{ weekday, type, removedExerciseIds,
│       exercises: [{ exercise, sets, minReps, maxReps, restSeconds, isCustom }] }]
│
├── workouts/{id}                # Entrenamientos
│     name, date, durationMin, routineId?,
│     exercises: [{ exercise, sets: [{ reps, weightKg }], comment? }]
│
├── routines/{id}                # Rutinas propias
│     name, description, templateName, createdAt, exercises: [...]
│
├── nutrition/{id}               # Comidas registradas
│     food: { name, kcal y macros por 100 g }, grams, date
│
└── water/{aaaa-mm-dd}           # Agua bebida ese día
      ml, date

assignedRoutines/{id}            # Rutinas que un entrenador asigna a un usuario
    (campos de la rutina), trainerId, trainerName,
    userId, userName, createdAt

exercises/{id}                   # Catálogo de ejercicios (solo admins escriben)
    name, muscleGroup, equipment, level,
    pattern, type ("multiarticular" | "aislamiento"), stressedZones

foods/{id}                       # Catálogo de alimentos (solo admins escriben)
    name, kcalPer100, proteinPer100, carbsPer100, fatPer100

routineTemplates/{id}            # Plantillas de rutina (solo admins escriben)
    name, description, templateName, recommendedDays, exercises: [...]
```

Los entrenos, rutinas y planes guardan una **copia** de cada ejercicio, así que se siguen viendo bien aunque el admin cambie o borre el ejercicio del catálogo.

El catálogo (85 ejercicios, alimentos y plantillas) está en Firestore y no hay listas fijas en el código. La primera vez, un admin entra en **Administración → Catálogo → Cargar catálogo inicial**, que sube los datos de [`assets/seed/catalog.json`](assets/seed/catalog.json). A partir de ahí se edita desde la app.

### Roles y seguridad

Las reglas de [`firestore.rules`](firestore.rules) hacen que:

- cada usuario solo lea y escriba sus propios datos, y nadie pueda cambiarse el rol a sí mismo;
- los entrenadores lean los entrenos (no la nutrición) para sus estadísticas e informes;
- un admin pueda hacer a otro usuario **usuario** o **entrenador**, pero no darle el rol de admin ni quitárselo a otro admin. El rol de admin solo se pone a mano en la consola de Firebase;
- solo los admins cambien el catálogo.

Cada vez que cambian hay que publicarlas, con `firebase deploy --only firestore:rules` o pegándolas en la consola de Firebase (Firestore → Reglas).

## Próximos pasos

- [ ] Editar entrenamientos y comidas ya guardados (ahora mismo solo se pueden crear y borrar).
- [ ] Avisar al usuario cuando falla una escritura en Firestore.
- [ ] Tests unitarios de las estadísticas (`stats.dart`).
- [ ] Versión para iOS.
