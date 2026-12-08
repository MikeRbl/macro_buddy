import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:macrobuddy/features/workout/active_workout_screen.dart';
import 'package:macrobuddy/features/workout/voice_guide.dart';
import 'package:macrobuddy/features/workout/workout_models.dart';
import 'package:macrobuddy/features/workout/workout_preview_screen.dart';
import 'package:macrobuddy/theme/app_theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _squat = PreviewExercise(
  id: 'ex1',
  name: 'Sentadilla',
  sets: 2,
  minReps: 8,
  maxReps: 10,
  isBodyweight: true,
);

const _pushup = PreviewExercise(
  id: 'ex2',
  name: 'Lagartijas',
  sets: 1,
  minReps: 12,
  maxReps: 12,
  isBodyweight: true,
);

Widget _app(Widget child) => ProviderScope(
  child: MaterialApp(theme: AppTheme.dark, home: child),
);

void main() {
  setUpAll(() => GoogleFonts.config.allowRuntimeFetching = false);

  group('VoiceLines', () {
    test('rango, objetivo fijo y sugerencia', () {
      expect(VoiceLines.reps(minReps: 8, maxReps: 12), '8 a 12');
      expect(VoiceLines.reps(minReps: 10, maxReps: 10), '10');
      expect(VoiceLines.reps(minReps: 8, maxReps: 12, target: 11), '11');
    });

    test('anuncio de serie', () {
      expect(
        VoiceLines.set(
          exercise: 'Press de banca',
          setNumber: 1,
          totalSets: 3,
          reps: '8 a 12',
          weight: 135,
          intro: true,
          firstExercise: true,
        ),
        'Primer ejercicio: Press de banca. Serie 1 de 3. '
        '8 a 12 repeticiones, con 135 libras.',
      );
      expect(
        VoiceLines.set(
          exercise: 'Remo',
          setNumber: 3,
          totalSets: 3,
          reps: '10',
        ),
        'Remo. Última serie. 10 repeticiones.',
      );
      expect(
        VoiceLines.set(
          exercise: 'Remo',
          setNumber: 0,
          totalSets: 3,
          reps: '10',
          warmup: true,
          weight: 42.5,
        ),
        'Remo. Serie de calentamiento. 10 repeticiones, con 42.5 libras.',
      );
    });

    test('descanso', () {
      expect(VoiceLines.rest(90), 'Descansa 90 segundos.');
      expect(VoiceLines.rest(60), 'Descansa 1 minuto.');
      expect(
        VoiceLines.rest(120, nextExercise: 'Dominadas'),
        'Descansa 2 minutos. Sigue: Dominadas.',
      );
    });
  });

  group('Entrenamiento con guía por voz', () {
    late List<String> said;

    setUp(() {
      said = [];
      VoiceGuide.debugOnSay = said.add;
    });

    tearDown(() => VoiceGuide.debugOnSay = null);

    testWidgets('apagada por defecto: no dice nada', (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        _app(const ActiveWorkoutScreen(exercises: [_squat, _pushup])),
      );
      await tester.pumpAndSettle();
      expect(said, isEmpty);
      expect(find.byTooltip('Encender guía por voz'), findsOneWidget);
    });

    testWidgets('anuncia inicio, descanso, siguiente serie y final', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({'voice_guide_enabled': true});
      tester.view.physicalSize = const Size(390 * 3, 844 * 3);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        _app(
          const ActiveWorkoutScreen(
            exercises: [_squat, _pushup],
            workoutName: 'Pierna',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 50));

      expect(
        said.last,
        'Vamos a entrenar: Pierna. Primer ejercicio: Sentadilla. '
        'Serie 1 de 2. 8 a 10 repeticiones.',
      );
      expect(find.byTooltip('Apagar guía por voz'), findsOneWidget);

      // Escribe las reps de la siguiente serie con el teclado propio y la
      // marca con su ✓.
      Future<void> logReps(String reps) async {
        await tester.tap(find.text('8-10').first);
        await tester.pump(const Duration(milliseconds: 300));
        await tester.tap(find.text(reps).last);
        await tester.pump();
        await tester.tap(find.byIcon(Icons.check).last);
        await tester.pump();
      }

      await logReps('9');
      expect(said.last, 'Descansa 90 segundos.');

      // A falta de 10 s avisa; al terminar dice la serie 2.
      await tester.pump(const Duration(seconds: 80));
      expect(said.last, 'Diez segundos.');
      await tester.pump(const Duration(seconds: 10));
      expect(said.last, 'Sentadilla. Última serie. 8 a 10 repeticiones.');

      // Al terminar el ejercicio avisa cuál sigue; "Saltar" lo anuncia.
      await logReps('8');
      expect(
        said.last,
        'Ejercicio terminado. Descansa 90 segundos. Sigue: Lagartijas.',
      );
      await tester.pump(const Duration(milliseconds: 500));
      await tester.tap(find.text('Saltar'));
      await tester.pump();
      expect(
        said.last,
        'Siguiente ejercicio: Lagartijas. Serie 1 de 1. 12 repeticiones.',
      );

      // Último ejercicio: "Más" › marcar todo.
      await tester.tap(find.text('Más'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Marcar todo como hecho'));
      await tester.pumpAndSettle();
      expect(said.last, VoiceLines.allDone);

      // Apagar: deja de hablar y se recuerda.
      await tester.tap(find.byTooltip('Apagar guía por voz'));
      await tester.pump();
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('voice_guide_enabled'), isFalse);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 3));
    });

    testWidgets('la vista previa tiene el interruptor y lo recuerda', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        _app(const WorkoutPreviewScreen(title: 'Pierna', exercises: [_squat])),
      );
      await tester.pumpAndSettle();

      final finder = find.byKey(const ValueKey('voice-guide-switch'));
      expect(tester.widget<SwitchListTile>(finder).value, isFalse);
      await tester.tap(finder);
      await tester.pumpAndSettle();
      expect(tester.widget<SwitchListTile>(finder).value, isTrue);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool('voice_guide_enabled'), isTrue);
    });
  });
}
