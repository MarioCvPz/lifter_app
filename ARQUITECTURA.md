# Arquitectura de LiFTeR+

LiFTeR+ es una app de Flutter organizada en tres capas: **pantallas**, **lógica y estado** y **modelos**. Cada capa solo usa la de debajo. Los datos viven en Firebase (Authentication y Cloud Firestore).

```
  screens/  widgets/  theme/      Lo que ve el usuario
            │
            ▼  leen el estado y llaman a sus acciones
  data/                           Lógica y estado (AppStore + cálculos)
            │
            ▼  usan las clases de datos
  models/                         Clases que se guardan en Firestore
            │
            ▼
  Firebase (Auth + Firestore)
```

El esquema de la base de datos está dibujado en [docs/Diagrama_base_de_datos.png](docs/Diagrama_base_de_datos.png).

## Carpetas de `lib/`

```
lib/
├── main.dart                 Arranca Firebase y la app
├── app.dart                  Tema y primera pantalla (login, cuestionario o app)
├── firebase_options.dart     Configuración de Firebase para la web
│
├── models/                   CLASES DE DATOS (una por tema)
│   ├── models.dart           Índice: basta con importar este archivo
│   ├── user.dart             Perfil, rol y opciones del cuestionario
│   ├── catalog.dart          Ejercicios y alimentos del catálogo
│   ├── workout.dart          Entrenos, rutinas y rutinas asignadas
│   ├── plan.dart             Plan de entrenamiento generado
│   ├── nutrition.dart        Comidas y objetivo de macros
│   ├── daily_log.dart        Peso y pasos (un registro por día)
│   └── trainer.dart          Vínculo entrenador–cliente, objetivos y respuestas
│
├── data/                     LÓGICA Y ESTADO
│   ├── store/                Estado central de la app
│   │   ├── app_store.dart    Estado, sesión y escucha de Firestore en tiempo real
│   │   └── *_actions.dart    Acciones por tema (ver tabla de abajo)
│   ├── auth/                 Login, registro, Google y recuperar contraseña
│   ├── catalog/              Carga del catálogo inicial (assets/seed/catalog.json)
│   ├── workouts/             Generador del plan y entreno en curso
│   ├── nutrition/            Cálculo de calorías y macros
│   ├── progress/             Estadísticas, nota semanal e insignias
│   ├── trainer/              Clientes, informes Excel/PDF y códigos de entrenador
│   └── common/               Formatos de fechas y números
│
├── screens/                  PANTALLAS (una carpeta por sección)
│   ├── auth/                 Login y registro
│   ├── onboarding/           Cuestionario inicial (steps/: un archivo por pregunta)
│   ├── shell/                Barra de navegación con las 5 pestañas
│   ├── home/                 Inicio
│   ├── workouts/             Entrenos: vista previa, entreno en directo y resumen
│   ├── progress/             Progreso semanal, pasos y peso
│   ├── nutrition/            Nutrición y buscador de alimentos
│   ├── profile/              Perfil, editar perfil y ajustes de entrenamiento
│   ├── routines/             Rutinas y plantillas
│   ├── trainer/              Modo entrenador: clientes, ficha, solicitudes y notas
│   └── admin/                Panel de admin: resumen, roles y catálogo
│
├── widgets/                  Piezas comunes: barra superior, barra de navegación,
│                             ayuda ⓘ, diálogos, ajuste de ancho en web
└── theme/                    Temas oscuro y claro
```

Las carpetas de `data/` se llaman igual que las de `screens/` cuando tratan del mismo tema. Por ejemplo, la pantalla de Nutrición está en `screens/nutrition/` y su cálculo de macros en `data/nutrition/`.

## AppStore: el estado central

`AppStore` ([data/store/app_store.dart](lib/data/store/app_store.dart)) guarda en memoria todo lo que muestran las pantallas. Escucha Firestore, así que cualquier cambio llega solo a todas ellas. Las pantallas lo obtienen con `SessionScope.of(context)`.

Sus acciones están repartidas por tema:

| Archivo | Acciones |
| --- | --- |
| `plan_and_workouts_actions.dart` | Completar el cuestionario, cambiar el plan, guardar entrenos y rutinas |
| `nutrition_actions.dart` | Añadir y quitar comidas, sumar agua |
| `body_log_actions.dart` | Registrar y borrar peso y pasos |
| `my_trainer_actions.dart` | Cliente: pedir entrenador, dejarlo, volver a sus objetivos automáticos |
| `trainer_actions.dart` | Entrenador: código, solicitudes, clientes, su plan y objetivos, notas y rutinas asignadas |
| `admin_actions.dart` | Admin: usuarios y roles, catálogo, lecturas para los paneles |
| `preferences_actions.dart` | Tema claro u oscuro y modo usuario / entrenador |

Todas se llaman igual desde cualquier pantalla, por ejemplo `store.addNutrition(entry)`.

## Cómo fluye una acción

Ejemplo: el usuario añade una comida.

1. **Pantalla.** En [food_catalog_screen.dart](lib/screens/nutrition/food_catalog_screen.dart) el usuario elige el alimento y, en la hoja [add_food_sheet.dart](lib/screens/nutrition/add_food_sheet.dart), los gramos.
2. **Acción.** Llama a `store.addNutrition(entry)` ([nutrition_actions.dart](lib/data/store/nutrition_actions.dart)), que lo guarda en `users/{uid}/nutrition`.
3. **Estado.** `AppStore` recibe el cambio de Firestore, actualiza la lista y avisa a las pantallas.
4. **Pantallas.** Inicio, Nutrición y Progreso se redibujan con las calorías nuevas.

## Dónde mirar para cambiar algo

| Quiero cambiar… | Archivo |
| --- | --- |
| Qué campos se guardan de algo | `models/<tema>.dart` |
| Cómo se guarda o se borra algo | `data/store/<tema>_actions.dart` |
| Cómo se genera el plan de entrenamiento | `data/workouts/routine_generator.dart` |
| Cómo se calculan las calorías | `data/nutrition/nutrition_calculator.dart` |
| La nota semanal o las insignias | `data/progress/` |
| Los informes del entrenador | `data/trainer/report_export.dart` |
| Una pantalla | `screens/<sección>/` |
| El texto de ayuda ⓘ de una pantalla | `widgets/help.dart` |
| Colores y tipografía | `theme/app_theme.dart` |
| Quién puede leer o escribir cada dato | `firestore.rules` |

## Tests

Están en [test/](test/), con un archivo por funcionalidad. Se ejecutan con `flutter test`.
