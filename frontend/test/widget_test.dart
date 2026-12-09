import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:macrobuddy/main.dart';
import 'package:macrobuddy/core/api/api_client.dart';

import 'package:macrobuddy/core/models/user.dart';
import 'package:macrobuddy/core/models/workout_session.dart';
import 'package:macrobuddy/features/auth/auth_controller.dart';
import 'package:macrobuddy/features/auth/login_screen.dart';
import 'package:macrobuddy/features/auth/register_screen.dart';
import 'package:macrobuddy/features/community/community_provider.dart';
import 'package:macrobuddy/features/community/community_screen.dart';
import 'package:macrobuddy/features/create_program/create_program_screen.dart';
import 'package:macrobuddy/features/dashboard/dashboard_provider.dart';
import 'package:macrobuddy/features/dashboard/dashboard_screen.dart';
import 'package:macrobuddy/features/navigation/main_scaffold.dart';
import 'package:macrobuddy/features/profile/edit_profile_screen.dart';
import 'package:macrobuddy/features/profile/profile_screen.dart';
import 'package:macrobuddy/features/workout/active_workout_screen.dart';
import 'package:macrobuddy/features/workout/exercise_info_sheet.dart';
import 'package:macrobuddy/features/workout/workout_models.dart';
import 'package:macrobuddy/features/workout/workout_preview_screen.dart';
import 'package:macrobuddy/core/models/workout_plan.dart';
import 'package:macrobuddy/features/workouts/create_workout_screen.dart';
import 'package:macrobuddy/features/workouts/workouts_provider.dart';
import 'package:macrobuddy/features/workouts/workouts_screen.dart';

final _fixtureExercises = [
  PreviewExercise(
    name: 'Bench Press',
    muscles: const ['Chest'],
    sets: 3,
    minReps: 8,
    maxReps: 10,
    rir: 1,
    isBodyweight: false,
  ),
  PreviewExercise(
    name: 'Pull Up',
    muscles: const ['Back'],
    sets: 3,
    minReps: 8,
    maxReps: 12,
    rir: 0,
    isBodyweight: true,
  ),
];

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('Login screen renders its fields and button', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: LoginScreen())),
    );

    expect(find.text('Inicia sesión'), findsOneWidget);
    expect(find.text('Correo electrónico'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(
      find.widgetWithText(ElevatedButton, 'Iniciar sesión'),
      findsOneWidget,
    );
    expect(find.byIcon(Icons.visibility), findsOneWidget);
  });

  testWidgets('Register wizard shows step 1 credentials', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: RegisterScreen())),
    );

    expect(find.text('Paso 1 de 2'), findsOneWidget);
    expect(find.text('Crea tu cuenta'), findsOneWidget);
    expect(find.text('Nombre'), findsOneWidget);
    expect(find.text('Nombre de usuario'), findsOneWidget);
    expect(find.text('Correo electrónico'), findsOneWidget);
    expect(find.text('Contraseña'), findsOneWidget);
    expect(find.text('Confirmar contraseña'), findsOneWidget);
    expect(find.widgetWithText(ElevatedButton, 'Siguiente'), findsOneWidget);
  });

  testWidgets('Register step 1 rejects mismatched passwords', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: RegisterScreen())),
    );

    await tester.enterText(find.byType(TextField).at(0), 'Miguel');
    await tester.enterText(find.byType(TextField).at(1), 'bigmike');
    await tester.enterText(find.byType(TextField).at(2), 'mike@test.com');
    await tester.enterText(find.byType(TextField).at(3), 'Tortuga27x');
    await tester.enterText(find.byType(TextField).at(4), 'Distinto27x');

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Siguiente'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Siguiente'));
    await tester.pump();

    expect(find.text('Las contraseñas no coinciden.'), findsOneWidget);
    expect(find.text('Paso 1 de 2'), findsOneWidget);
  });

  Future<void> fillStep1(
    WidgetTester tester, {
    String password = 'Tortuga27x',
  }) async {
    await tester.enterText(find.byType(TextField).at(0), 'Miguel');
    await tester.enterText(find.byType(TextField).at(1), 'bigmike');
    await tester.enterText(find.byType(TextField).at(2), 'mike@test.com');
    await tester.enterText(find.byType(TextField).at(3), password);
    await tester.enterText(find.byType(TextField).at(4), password);
  }

  Widget registerWith(String? availabilityError) => ProviderScope(
    overrides: [
      apiClientProvider.overrideWithValue(
        _FakeAvailabilityClient(availabilityError),
      ),
    ],
    child: const MaterialApp(home: RegisterScreen()),
  );

  testWidgets('Register step 1 rejects weak passwords', (tester) async {
    await tester.pumpWidget(registerWith(null));
    await fillStep1(tester, password: '123456789');

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Siguiente'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Siguiente'));
    await tester.pump();

    expect(
      find.textContaining('mayúscula, una minúscula y un número'),
      findsOneWidget,
    );
    expect(find.text('Paso 1 de 2'), findsOneWidget);
  });

  testWidgets('Register step 1 stops if the username is taken', (tester) async {
    const taken = 'Ese nombre de usuario ya está en uso. Elige otro.';
    await tester.pumpWidget(registerWith(taken));
    await fillStep1(tester);

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Siguiente'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Siguiente'));
    await tester.pumpAndSettle();

    expect(find.text(taken), findsOneWidget);
    expect(find.text('Paso 1 de 2'), findsOneWidget);
  });

  testWidgets('Register step 1 advances when passwords match', (tester) async {
    await tester.pumpWidget(registerWith(null));
    await fillStep1(tester);

    await tester.ensureVisible(
      find.widgetWithText(ElevatedButton, 'Siguiente'),
    );
    await tester.tap(find.widgetWithText(ElevatedButton, 'Siguiente'));
    await tester.pumpAndSettle();

    expect(find.text('Paso 2 de 2'), findsOneWidget);
  });

  testWidgets('Dashboard renders its sections', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: DashboardScreen())),
    );

    expect(find.text('MACROBUDDY'), findsOneWidget);
    expect(find.text('Hoy'), findsOneWidget);
    expect(find.text('Insights y análisis'), findsOneWidget);
    expect(find.text('Hábitos'), findsOneWidget);
    // Leyenda del card de anillos nuevo.
    expect(find.text('Calorías'), findsOneWidget);
    expect(find.text('Entrenamiento'), findsOneWidget);
    expect(find.text('Pasos'), findsOneWidget);
  });

  testWidgets('Main scaffold: 4 pestañas y FAB contextual', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: MainScaffold())),
    );
    await tester.pump();

    // Barra flotante: 4 pestañas de navegación. Sin botón central en ella.
    expect(find.text('Dash'), findsOneWidget);
    expect(find.text('Nutrición'), findsOneWidget);
    expect(find.text('Workout'), findsOneWidget);
    expect(find.text('Perfil'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsNothing);

    // El + es un FAB contextual encima de la barra (Dashboard: activo).
    expect(find.byType(FloatingActionButton), findsOneWidget);
  });

  testWidgets('Navigation switches tabs and quick action sheets open', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: MainScaffold())),
    );
    await tester.pump();

    // En Dashboard el FAB abre el menú rápido.
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Acciones rápidas'), findsOneWidget);
    // El menú ofrece las tres acciones pedidas.
    expect(find.text('Registrar alimento'), findsOneWidget);
    expect(find.text('Registrar peso corporal'), findsOneWidget);
    expect(find.text('Iniciar entrenamiento'), findsOneWidget);

    // Vuelta: la hoja ofrece su propio botón de cerrar (X).
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();

    // En Workouts el FAB abre su menú próprio.
    await tester.tap(find.text('Workout'));
    await tester.pump();
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    expect(find.text('Entrenar'), findsOneWidget);
    expect(find.text('Entrenamiento libre'), findsOneWidget);
    expect(find.text('Crear entrenamiento'), findsOneWidget);
    expect(find.text('Crear programa'), findsWidgets);
    // Opciones redundantes que se quitaron del menú.
    expect(find.text('Añadir ejercicio'), findsNothing);
    expect(find.text('Iniciar entrenamiento vacío'), findsNothing);

    // Vuelta a Dashboard: la píldora navega de vuelta.
    await tester.tap(find.byIcon(Icons.close));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Dash'));
    await tester.pump();
    expect(find.text('MACROBUDDY'), findsOneWidget);

    // En Perfil el FAB queda oculto (pumpAndSettle: la arena de gestos del
    // FAB/hero necesita frames extra antes de aplicar el cambio de tab).
    await tester.tap(find.text('Perfil'));
    await tester.pumpAndSettle();
    expect(find.byType(FloatingActionButton), findsNothing);
  });

  testWidgets(
    'Workouts screen shows empty state without the old More section',
    (tester) async {
      await tester.pumpWidget(
        const ProviderScope(child: MaterialApp(home: WorkoutsScreen())),
      );

      expect(find.text('WORKOUT'), findsOneWidget);
      expect(find.text('Programa activo'), findsOneWidget);
      expect(find.text('Aún no tienes un programa'), findsOneWidget);
      expect(find.text('Entrenar sin rutina'), findsOneWidget);
      // Historial sigue en el encabezado; el + del encabezado se quitó (el FAB
      // es el único menú para crear).
      expect(find.byTooltip('Historial'), findsOneWidget);
      expect(find.byTooltip('Agregar'), findsNothing);
      await tester.scrollUntilVisible(find.text('Récords personales'), 200);
      expect(find.text('Récords personales'), findsOneWidget);
      // "Más" repetía lo del botón +.
      expect(find.text('Más'), findsNothing);
    },
  );

  testWidgets('Program editor shows tabs, empty state and footer', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ProgramEditorScreen())),
    );
    await tester.pumpAndSettle();

    // Programa nuevo: abre primero sus ajustes (nombre, duración, color).
    expect(find.text('Ajustes del programa'), findsOneWidget);
    await tester.tap(find.text('Listo'));
    await tester.pumpAndSettle();

    expect(find.text('Crear programa'), findsOneWidget);
    expect(find.text('Entreno A'), findsWidgets);
    expect(find.text('Duración: 8 ciclos'), findsOneWidget);
    expect(find.text('Guardar sin activar'), findsOneWidget);
    expect(find.text('Activar programa'), findsOneWidget);
    expect(find.textContaining('aún no tiene ejercicios'), findsOneWidget);
  });

  testWidgets('Workout preview renders exercises and footer', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: WorkoutPreviewScreen(
            title: 'Entreno A',
            exercises: _fixtureExercises,
          ),
        ),
      ),
    );

    expect(find.text('Entreno A'), findsOneWidget);
    expect(find.text('Guía por voz'), findsOneWidget);
    expect(find.text('2 Ejercicios'), findsOneWidget);
    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('Iniciar entrenamiento'), findsOneWidget);
    expect(find.text('Activar programa'), findsNothing);
    expect(find.text('Actualizar plan'), findsNothing);
  });

  testWidgets('Workout preview shows empty state without exercises', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: WorkoutPreviewScreen(title: 'Entreno A')),
      ),
    );

    expect(
      find.textContaining('Este entrenamiento no tiene ejercicios.'),
      findsOneWidget,
    );
  });

  testWidgets('Active workout shows timer and set table', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          home: ActiveWorkoutScreen(exercises: _fixtureExercises),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('0:00:00'), findsOneWidget);
    expect(find.text('Bench Press'), findsWidgets);
    expect(find.text('Serie'), findsOneWidget);
    expect(find.text('Anterior'), findsOneWidget);
    expect(find.text('Reps'), findsOneWidget);
    expect(find.text('Lb'), findsOneWidget);
    // Fila de acciones corta: lo poco usado vive en "Más".
    expect(find.text('Info'), findsOneWidget);
    expect(find.text('Cambiar'), findsOneWidget);
    expect(find.text('Más'), findsOneWidget);
    expect(find.text('Calentamiento'), findsNothing);
    expect(find.text('Completar todo'), findsNothing);
    expect(find.byTooltip('Encender guía por voz'), findsOneWidget);
    expect(find.text('Agregar serie'), findsOneWidget);
    // El selector de RIR vive en el teclado propio, oculto hasta tocar una
    // casilla.
    expect(find.text('RIR'), findsNothing);
    expect(find.text('Terminar entrenamiento'), findsOneWidget);
  });

  testWidgets('Exercise info sheet renders details without video controls', (
    tester,
  ) async {
    const exercise = PreviewExercise(
      name: 'Bench Press',
      muscles: ['Chest'],
      isBodyweight: false,
      target: 'Pectoralis',
      equipment: 'Barbell',
      instructions: 'Press the bar from your chest.',
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: ExerciseInfoSheet(exercise: exercise)),
      ),
    );

    expect(find.text('Bench Press'), findsOneWidget);
    expect(find.text('Objetivo'), findsOneWidget);
    expect(find.text('Pectoralis'), findsOneWidget);
    expect(find.text('Equipo'), findsOneWidget);
    expect(find.text('Barbell'), findsOneWidget);
    expect(find.text('Instrucciones'), findsOneWidget);
    expect(find.byIcon(Icons.speed), findsNothing);
  });

  testWidgets('More screen shows profile, dark toggle and logout', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: ProfileScreen())),
    );
    await tester.pump();

    expect(find.text('CONFIGURACIÓN PERSONAL'), findsOneWidget);
    expect(find.text('MI ENTRENADOR'), findsOneWidget);
    expect(find.text('Editar perfil'), findsOneWidget);
    // Comunidad se eliminó del perfil (ui_corrections_plan.md §4).
    expect(find.text('Comunidad'), findsNothing);
    expect(find.text('Cerrar sesión'), findsOneWidget);
    expect(find.text('Mis alimentos'), findsOneWidget);
    // Cronómetro y temporizador ya vienen en cualquier teléfono.
    expect(find.text('Herramientas'), findsNothing);
    // Atribución ODbL: visible en el pie y en la pantalla "Acerca de".
    expect(find.textContaining('Open Food Facts'), findsOneWidget);
    await tester.ensureVisible(find.text('Acerca de'));
    await tester.tap(find.text('Acerca de'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Open Database License'), findsOneWidget);
    expect(find.text('https://openfoodfacts.org'), findsOneWidget);
  });

  testWidgets(
    'Edit profile screen shows all fields and locks navigation when incomplete',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          authControllerProvider.overrideWith(
            () => _TestAuthController(
              const AuthState(
                user: AuthUser(
                  id: 'u1',
                  username: 'bigmike',
                  email: 'mike@test.com',
                  fullName: null,
                  weight: null,
                  height: null,
                ),
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: EditProfileScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('Editar Perfil'), findsOneWidget);
      expect(find.text('Nombre completo'), findsOneWidget);
      expect(find.text('Nombre de usuario'), findsOneWidget);
      expect(find.text('Guardar Cambios'), findsOneWidget);

      final popScope =
          tester.widget(find.byWidgetPredicate((w) => w is PopScope))
              as PopScope;
      expect(popScope.canPop, isFalse);

      final appBar = tester.widget<AppBar>(find.byType(AppBar));
      expect(appBar.automaticallyImplyLeading, isFalse);

      // Pressing Guardar Cambios with empty fields shows error SnackBar
      await tester.ensureVisible(find.text('Guardar Cambios'));
      await tester.tap(find.text('Guardar Cambios'));
      await tester.pump();

      expect(
        find.text('Por favor completa tu nombre, peso y altura.'),
        findsOneWidget,
      );
    },
  );

  testWidgets('Edit profile screen allows pop when profile is complete', (
    tester,
  ) async {
    final container = ProviderContainer(
      overrides: [
        authControllerProvider.overrideWith(
          () => _TestAuthController(
            const AuthState(
              user: AuthUser(
                id: 'u1',
                username: 'bigmike',
                email: 'mike@test.com',
                fullName: 'Big Mike',
                weight: 85.0,
                height: 182.0,
              ),
            ),
          ),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: EditProfileScreen()),
      ),
    );
    await tester.pump();

    final popScope =
        tester.widget(find.byWidgetPredicate((w) => w is PopScope)) as PopScope;
    expect(popScope.canPop, isTrue);

    final appBar = tester.widget<AppBar>(find.byType(AppBar));
    expect(appBar.automaticallyImplyLeading, isTrue);
  });

  testWidgets('Create workout screen renders empty state and actions', (
    tester,
  ) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: CreateWorkoutScreen())),
    );

    expect(find.text('Crear entrenamiento'), findsOneWidget);
    expect(find.text('Nombre del entrenamiento'), findsOneWidget);
    expect(find.text('Sin ejercicios todavía'), findsOneWidget);
    expect(find.text('Agregar ejercicios'), findsOneWidget);
    expect(find.text('Guardar en biblioteca'), findsOneWidget);
  });

  testWidgets('Empty active workout shows free workout state', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(
        child: MaterialApp(home: ActiveWorkoutScreen(exercises: [])),
      ),
    );
    await tester.pump();

    expect(
      find.text('Entrenamiento libre. Agrega ejercicios para comenzar.'),
      findsOneWidget,
    );
    expect(find.text('Agregar ejercicio'), findsOneWidget);
    expect(find.text('Terminar entrenamiento'), findsOneWidget);
  });

  testWidgets('App is permanently dark with no appearance setting', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MacrobuddyApp(),
      ),
    );
    await tester.pump();

    expect(
      Theme.of(tester.element(find.text('Inicia sesión'))).brightness,
      Brightness.dark,
    );
    expect(find.byType(SwitchListTile), findsNothing);
  });

  testWidgets('Community screen shows title and empty states', (tester) async {
    await tester.pumpWidget(
      const ProviderScope(child: MaterialApp(home: CommunityScreen())),
    );
    await tester.pump();

    expect(find.text('Comunidad'), findsOneWidget);
    expect(find.text('Entrenando ahora'), findsOneWidget);
    expect(find.text('El gimnasio está vacío en este momento'), findsOneWidget);
    expect(find.text('Actividad global'), findsOneWidget);
  });

  testWidgets(
    'Community screen renders training vs online border and enables tap only for training',
    (tester) async {
      final container = ProviderContainer(
        overrides: [
          communityProvider.overrideWith(
            () => _TestCommunityController(
              const CommunityState(
                activeUsers: [
                  ActiveUser(
                    userId: 'u1',
                    username: 'IronMike',
                    status: 'training',
                  ),
                  ActiveUser(
                    userId: 'u2',
                    username: 'LazyBob',
                    status: 'online',
                  ),
                ],
              ),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: CommunityScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('IronMike'), findsOneWidget);
      expect(find.text('LazyBob'), findsOneWidget);

      // Verify containers decoration border
      final containers = tester.widgetList<Container>(
        find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Container),
        ),
      );
      final trainingContainer = containers.firstWhere(
        (c) =>
            c.decoration is BoxDecoration &&
            (c.decoration as BoxDecoration).border != null &&
            ((c.decoration as BoxDecoration).border as Border).top.color ==
                Colors.greenAccent,
      );
      expect(trainingContainer, isNotNull);

      // Tap on training user opens sheet
      await tester.tap(find.text('IronMike'));
      await tester.pumpAndSettle();
      expect(find.text('Fuego'), findsOneWidget);
      expect(find.text('Fuerza'), findsOneWidget);
      expect(find.text('Pesas'), findsOneWidget);

      // Close bottom sheet
      await tester.tap(find.text('Fuego'));
      await tester.pumpAndSettle();

      // Tap on online user does not open bottom sheet
      await tester.tap(find.text('LazyBob'));
      await tester.pumpAndSettle();
      expect(find.text('Fuego'), findsNothing);
    },
  );

  testWidgets(
    'Dashboard renders bar chart and TableCalendar when user has workouts',
    (tester) async {
      final now = DateTime.now();
      final mockSessions = [
        WorkoutSession(
          id: 's1',
          date: now,
          sets: const [
            WorkoutSessionSet(
              setNumber: 1,
              weight: 100,
              reps: 10,
              isWarmup: false,
            ),
            WorkoutSessionSet(
              setNumber: 2,
              weight: 120,
              reps: 8,
              isWarmup: false,
            ),
          ],
        ),
      ];

      final container = ProviderContainer(
        overrides: [dashboardProvider.overrideWith((ref) => mockSessions)],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );
      await tester.pump();

      expect(find.text('MACROBUDDY'), findsOneWidget);
      expect(find.text('Insights y análisis'), findsOneWidget);
      expect(find.text('Volumen total (Lb)'), findsOneWidget);
      expect(find.text('Total: 1960 lb'), findsOneWidget);
      expect(find.text('Actividad mensual'), findsOneWidget);
      expect(find.text('1 entreno registrado'), findsOneWidget);
      expect(find.text('Entrenado'), findsOneWidget);
      expect(
        find.text(
          'Sin datos todavía. Completa tu primer entrenamiento para ver tus métricas.',
        ),
        findsNothing,
      );
    },
  );

  testWidgets(
    'Active workout warmup set (W) hides RIR input and keeps row in view when done',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: ActiveWorkoutScreen(exercises: _fixtureExercises),
          ),
        ),
      );
      await tester.pump();

      // Add a warmup set (desde la hoja "Más" del ejercicio)
      await tester.tap(find.text('Más'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Agregar serie de calentamiento'));
      await tester.pumpAndSettle();

      expect(find.text('W'), findsOneWidget);

      // Open the keypad on the warmup row's weight cell.
      final lbX = tester.getCenter(find.text('Lb')).dx;
      final wY = tester.getCenter(find.text('W')).dy;
      await tester.tapAt(Offset(lbX, wY));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump();

      // Warmup rows don't log RIR: the RIR picker is hidden.
      expect(find.text('RIR'), findsNothing);

      await tester.tap(find.text('5').last);
      await tester.tap(find.text('0').last);
      await tester.tap(find.text('Reps').last);
      await tester.pump();
      await tester.tap(find.text('1').last);
      await tester.tap(find.text('0').last);
      await tester.pump();

      // Mark the warmup set as done
      await tester.tap(find.byKey(const ValueKey('set-check-0')));
      await tester.pump();

      // Warmup set is still in the widget tree, values kept.
      expect(find.text('W'), findsOneWidget);
      expect(find.text('50'), findsOneWidget);
      expect(find.text('Ingresa peso y repeticiones'), findsNothing);
    },
  );

  testWidgets(
    'Active workout set validation prevents checking and shows SnackBar when fields empty',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: ActiveWorkoutScreen(exercises: _fixtureExercises),
          ),
        ),
      );
      await tester.pump();

      // First set has empty weight and reps
      await tester.tap(find.byKey(const ValueKey('set-check-0')));
      await tester.pump();

      expect(find.text('Ingresa peso y repeticiones'), findsOneWidget);
    },
  );

  testWidgets(
    'Active workout delete button removes exercise from active workout',
    (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: ActiveWorkoutScreen(exercises: _fixtureExercises),
          ),
        ),
      );
      await tester.pump();

      expect(find.text('Bench Press'), findsWidgets);
      await tester.tap(find.text('Más'));
      await tester.pumpAndSettle();
      final deleteBtn = find.text('Quitar este ejercicio');
      expect(deleteBtn, findsOneWidget);

      await tester.tap(deleteBtn);
      await tester.pumpAndSettle();

      expect(find.text('Bench Press'), findsNothing);
      expect(find.text('Pull Up'), findsWidgets);
    },
  );

  testWidgets('Workouts screen renders library items in ReorderableListView', (
    tester,
  ) async {
    final plans = [
      const WorkoutPlan(id: 'p1', name: 'Upper 1'),
      const WorkoutPlan(id: 'p2', name: 'Lower 1'),
    ];

    final container = ProviderContainer(
      overrides: [
        workoutProvider.overrideWith(
          () => _TestWorkoutController(WorkoutsState(workouts: plans)),
        ),
      ],
    );
    addTearDown(container.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: const MaterialApp(home: WorkoutsScreen()),
      ),
    );
    await tester.pump();

    expect(find.byType(ReorderableListView), findsOneWidget);
    // "Upper 1" aparece en el programa y en el botón "Empezar siguiente".
    expect(find.text('Upper 1'), findsNWidgets(2));
    expect(find.text('Lower 1'), findsOneWidget);
    expect(find.text('SIGUIENTE'), findsOneWidget);
  });

  testWidgets(
    'Dashboard dynamic goals calculate targets from library workouts',
    (tester) async {
      final plans = [
        const WorkoutPlan(
          id: 'p1',
          name: 'Upper 1',
          exercises: [
            WorkoutPlanExercise(
              exerciseId: 'e1',
              name: 'Bench Press',
              muscleGroup: 'Chest',
              sets: 4,
            ),
            WorkoutPlanExercise(
              exerciseId: 'e2',
              name: 'Incline Press',
              muscleGroup: 'Chest',
              sets: 3,
            ),
          ],
        ),
        const WorkoutPlan(
          id: 'p2',
          name: 'Lower 1',
          exercises: [
            WorkoutPlanExercise(
              exerciseId: 'e3',
              name: 'Squat',
              muscleGroup: 'Legs',
              sets: 5,
            ),
          ],
        ),
      ];

      final container = ProviderContainer(
        overrides: [
          workoutProvider.overrideWith(
            () => _TestWorkoutController(WorkoutsState(workouts: plans)),
          ),
        ],
      );
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(home: DashboardScreen()),
        ),
      );
      await tester.pump();

      // Card de anillos: objetivo del ciclo = nº de entrenos del programa
      // (Upper 1 + Lower 1 = 2 sesiones objetivo).
      expect(find.text('0 / 2 sesiones'), findsOneWidget);
      // Anillos de Calorías y Pasos con sus textos de contexto.
      expect(find.text('0 / — kcal'), findsOneWidget);
      expect(find.text('0 / 8.0k'), findsOneWidget);
    },
  );
}

class _TestWorkoutController extends WorkoutController {
  _TestWorkoutController(this._initialState);
  final WorkoutsState _initialState;

  @override
  WorkoutsState build() => _initialState;
}

class _TestCommunityController extends CommunityController {
  _TestCommunityController(this._initialState);
  final CommunityState _initialState;

  @override
  CommunityState build() => _initialState;

  @override
  void cheer(
    String targetUserId, {
    String? workoutId,
    String reactionType = 'fire',
  }) {}

  @override
  void updatePresence(String status) {}
}

class _TestAuthController extends AuthController {
  _TestAuthController(this._initialState);
  final AuthState _initialState;

  @override
  AuthState build() => _initialState;

  @override
  Future<String?> updateProfile({
    required String fullName,
    required String username,
    double? weight,
    double? bodyFat,
    double? height,
    String? gender,
    String? currentPassword,
    String? newPassword,
    double? targetCalories,
    double? targetProtein,
    double? targetCarbs,
    double? targetFats,
  }) async {
    return null;
  }
}

class _FakeAvailabilityClient extends ApiClient {
  _FakeAvailabilityClient(this.error);

  final String? error;

  @override
  Future<String?> checkAvailability({
    required String username,
    required String email,
  }) async => error;
}
