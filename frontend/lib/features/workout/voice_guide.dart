import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Guía por voz del entrenamiento: usa la voz del teléfono (o del navegador
/// en la versión web) para decir el ejercicio, la serie, las repeticiones y
/// el descanso. No necesita internet ni archivos de audio.

// ---------------------------------------------------------------- Frases ----

/// Frases que dice la guía. Funciones puras para poder probarlas sin TTS.
abstract final class VoiceLines {
  /// "8 a 12" o "10".
  static String reps({
    required int minReps,
    required int maxReps,
    int? target,
  }) {
    if (target != null && target > 0) return '$target';
    if (minReps == maxReps || minReps <= 0) return '$maxReps';
    return '$minReps a $maxReps';
  }

  static String _weight(double w) =>
      w == w.roundToDouble() ? '${w.round()}' : w.toStringAsFixed(1);

  /// "Press de banca. Serie 2 de 4. 8 a 12 repeticiones, con 135 libras."
  static String set({
    required String exercise,
    required int setNumber,
    required int totalSets,
    required String reps,
    bool warmup = false,
    double? weight,
    bool intro = false,
    bool firstExercise = false,
  }) {
    final b = StringBuffer();
    if (intro) {
      b.write(firstExercise ? 'Primer ejercicio: ' : 'Siguiente ejercicio: ');
      b.write('$exercise. ');
    } else {
      b.write('$exercise. ');
    }
    if (warmup) {
      b.write('Serie de calentamiento. ');
    } else if (setNumber == totalSets && totalSets > 1) {
      b.write('Última serie. ');
    } else {
      b.write('Serie $setNumber de $totalSets. ');
    }
    b.write('$reps repeticiones');
    if (weight != null && weight > 0)
      b.write(', con ${_weight(weight)} libras');
    b.write('.');
    return b.toString();
  }

  static String start(String? workoutName) => workoutName == null
      ? 'Vamos a entrenar.'
      : 'Vamos a entrenar: $workoutName.';

  static String rest(int seconds, {String? nextExercise}) {
    final time = seconds >= 60 && seconds % 60 == 0
        ? '${seconds ~/ 60} ${seconds == 60 ? 'minuto' : 'minutos'}'
        : '$seconds segundos';
    final next = nextExercise == null ? '' : ' Sigue: $nextExercise.';
    return 'Descansa $time.$next';
  }

  static const exerciseDone = 'Ejercicio terminado.';
  static const tenSeconds = 'Diez segundos.';
  static const allDone =
      '¡Terminaste todas las series! Toca terminar entrenamiento para guardar.';
  static const empty = 'Agrega un ejercicio para comenzar.';
}

// ------------------------------------------------------------------ Voz -----

/// Envoltura de flutter_tts. Una frase nueva corta la anterior, así nunca se
/// enciman los avisos.
class VoiceGuide {
  VoiceGuide();

  /// Para pruebas: recibe cada frase en vez de hablar con el TTS.
  @visibleForTesting
  static void Function(String text)? debugOnSay;

  FlutterTts? _tts;
  Future<void>? _init;
  bool _available = true;
  bool _disposed = false;

  Future<void> _ensureInit() => _init ??= _setup();

  Future<void> _setup() async {
    try {
      final tts = FlutterTts();
      _tts = tts;
      for (final lang in const ['es-MX', 'es-US', 'es-419', 'es-ES', 'es']) {
        final ok = await tts.isLanguageAvailable(lang);
        if (ok == true || ok == 1) {
          await tts.setLanguage(lang);
          break;
        }
      }
      // 0.5 es la velocidad normal en Android/iOS; en web 1.0 es normal.
      await tts.setSpeechRate(kIsWeb ? 1.0 : 0.5);
      await tts.setPitch(1.0);
      await tts.setVolume(1.0);
      if (!kIsWeb && defaultTargetPlatform == TargetPlatform.iOS) {
        // Baja el volumen de la música mientras habla y suena aunque el
        // teléfono esté en silencio.
        await tts.setSharedInstance(true);
        await tts.setIosAudioCategory(IosTextToSpeechAudioCategory.playback, [
          IosTextToSpeechAudioCategoryOptions.duckOthers,
          IosTextToSpeechAudioCategoryOptions.allowBluetoothA2DP,
        ], IosTextToSpeechAudioMode.voicePrompt);
      }
    } catch (e) {
      debugPrint('[VoiceGuide] voz no disponible: $e');
      _available = false;
    }
  }

  /// Dice [text], cortando lo que se estuviera diciendo.
  Future<void> say(String text) async {
    if (_disposed || text.trim().isEmpty) return;
    final hook = debugOnSay;
    if (hook != null) {
      hook(text);
      return;
    }
    await _ensureInit();
    final tts = _tts;
    if (!_available || tts == null || _disposed) return;
    try {
      await tts.stop();
      await tts.speak(text);
    } catch (e) {
      debugPrint('[VoiceGuide] no se pudo hablar: $e');
    }
  }

  Future<void> stop() async {
    try {
      await _tts?.stop();
    } catch (_) {}
  }

  void dispose() {
    _disposed = true;
    unawaited(stop());
  }
}

// ----------------------------------------------------------- Preferencia ----

const _prefKey = 'voice_guide_enabled';

/// Guía por voz encendida/apagada. Se recuerda entre sesiones.
class VoiceGuideEnabled extends Notifier<bool> {
  /// Completa cuando ya se leyó la preferencia guardada.
  Future<void> loaded = Future.value();

  @override
  bool build() {
    loaded = _load();
    return false;
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getBool(_prefKey);
      if (saved != null && saved != state) state = saved;
    } catch (_) {}
  }

  Future<void> set(bool value) async {
    state = value;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_prefKey, value);
    } catch (_) {}
  }

  Future<void> toggle() => set(!state);
}

final voiceGuideEnabledProvider = NotifierProvider<VoiceGuideEnabled, bool>(
  VoiceGuideEnabled.new,
);
