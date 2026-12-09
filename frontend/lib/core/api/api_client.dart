import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../config/api_config.dart';
import '../models/exercise.dart';

final apiClientProvider = Provider<ApiClient>((ref) => ApiClient());

class ApiException implements Exception {
  const ApiException(this.message, {this.statusCode});

  final String message;
  final int? statusCode;

  @override
  String toString() => message;
}

class ApiClient {
  ApiClient({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  /// Siempre lee la config viva: el usuario puede cambiar de servidor
  /// en runtime desde la pantalla de login (diálogo "Servidor").
  Uri _uri(String path) => Uri.parse('${ApiConfig.baseUrl}$path');

  Future<Map<String, dynamic>> _post(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    http.Response res;
    try {
      res = await _client
          .post(
            _uri(path),
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    }

    final Map<String, dynamic> decoded;
    try {
      decoded = res.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw const ApiException('Respuesta inválida del servidor.');
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        decoded['error'] as String? ?? 'Error (${res.statusCode})',
        statusCode: res.statusCode,
      );
    }
    return decoded;
  }

  Future<List<dynamic>> _getList(String path, {String? token}) async {
    http.Response res;
    try {
      res = await _client
          .get(
            _uri(path),
            headers: {if (token != null) 'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    }

    final List<dynamic> decoded;
    try {
      decoded = jsonDecode(res.body) as List<dynamic>;
    } catch (_) {
      throw const ApiException('Respuesta inválida del servidor.');
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException('Error (${res.statusCode})');
    }
    return decoded;
  }

  Future<Map<String, dynamic>> register({
    required String fullName,
    required String username,
    required String email,
    required String password,
    double? weight,
    double? height,
    double? bodyFat,
    String? gender,
    required String acceptedLegalVersion,
    required bool sensitiveDataConsent,
  }) {
    return _post('/api/auth/register', {
      'accepted_legal_version': acceptedLegalVersion,
      'sensitive_data_consent': sensitiveDataConsent,
      'full_name': fullName,
      'username': username,
      'email': email,
      'password': password,
      'weight': weight,
      'height': height,
      'body_fat': bodyFat,
      'gender': gender,
    });
  }

  /// Paso 1 del registro: devuelve el mensaje de error si el usuario o el
  /// correo ya están ocupados, o null si ambos están libres.
  Future<String?> checkAvailability({
    required String username,
    required String email,
  }) async {
    final res = await _post('/api/auth/check-availability', {
      'username': username,
      'email': email,
    });
    return res['error'] as String?;
  }

  /// Inicia sesión (o crea la cuenta) con el ID token de Google.
  Future<Map<String, dynamic>> loginWithGoogle({required String idToken}) {
    return _post('/api/auth/google', {'idToken': idToken});
  }

  Future<Map<String, dynamic>> verifyEmail({
    required String token,
    required String code,
  }) {
    return _post('/api/auth/verify-email', {'code': code}, token: token);
  }

  Future<Map<String, dynamic>> resendVerification({required String token}) {
    return _post('/api/auth/resend-verification', {}, token: token);
  }

  /// Config pública del backend (ID de cliente de Google). `{}` si falla.
  Future<Map<String, dynamic>> authConfig() async {
    try {
      final res = await _client
          .get(_uri('/api/auth/config'))
          .timeout(const Duration(seconds: 8));
      if (res.statusCode != 200) return const {};
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      return const {};
    }
  }

  /// Aviso de privacidad (`privacidad`) o Términos (`terminos`), públicos.
  Future<Map<String, dynamic>> getLegalDoc(String slug) async {
    http.Response res;
    try {
      res = await _client
          .get(_uri('/api/legal/$slug'))
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    }
    if (res.statusCode != 200) {
      throw ApiException(
        'Error (${res.statusCode})',
        statusCode: res.statusCode,
      );
    }
    try {
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw const ApiException('Respuesta inválida del servidor.');
    }
  }

  Future<Map<String, dynamic>> login({
    required String identifier,
    required String password,
  }) {
    return _post('/api/auth/login', {
      'identifier': identifier,
      'password': password,
    });
  }

  Future<Map<String, dynamic>> _patch(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    http.Response res;
    try {
      res = await _client
          .patch(
            _uri(path),
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    }

    final Map<String, dynamic> decoded;
    try {
      decoded = res.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw const ApiException('Respuesta inválida del servidor.');
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        decoded['error'] as String? ?? 'Error (${res.statusCode})',
        statusCode: res.statusCode,
      );
    }
    return decoded;
  }

  Future<List<Exercise>> fetchExercises() async {
    http.Response res;
    try {
      res = await _client
          .get(_uri('/api/exercises'))
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException('Error al cargar ejercicios (${res.statusCode}).');
    }

    final List<dynamic> decoded;
    try {
      decoded = jsonDecode(res.body) as List<dynamic>;
    } catch (_) {
      throw const ApiException('Respuesta inválida del servidor.');
    }
    return decoded
        .map((e) => Exercise.fromJson(e as Map<String, dynamic>))
        .toList();
  }

  Future<Map<String, dynamic>> updateProfile({
    required String token,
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
  }) {
    return _patch('/api/auth/profile', {
      'full_name': fullName,
      'username': username,
      'weight': weight,
      'bodyFat': bodyFat,
      'height': height,
      'gender': gender,
      'currentPassword': currentPassword,
      'newPassword': newPassword,
      'targetCalories': targetCalories,
      'targetProtein': targetProtein,
      'targetCarbs': targetCarbs,
      'targetFats': targetFats,
    }, token: token);
  }

  // ── Vínculo con el profesional ────────────────────────────────────────

  /// Marca la cuenta como profesional (nombre visible y especialidad).
  Future<Map<String, dynamic>> becomeProfessional({
    required String token,
    required String displayName,
    required String specialty,
  }) => _patch('/api/auth/profile', {
    'professional': {'displayName': displayName, 'specialty': specialty},
  }, token: token);

  /// Mis profesionales: vínculos activos y solicitudes pendientes.
  Future<List<dynamic>> myLinks({required String token}) =>
      _getList('/api/links/me', token: token);

  /// Canjea el código `MB-XXXX-XX` del profesional.
  /// `throws: ApiException` (código vencido, ya usado o inválido).
  Future<Map<String, dynamic>> redeemLinkCode({
    required String token,
    required String code,
  }) => _post('/api/links/redeem', {'code': code}, token: token);

  Future<void> unlinkCoach({
    required String token,
    required String linkId,
  }) async {
    http.Response res;
    try {
      res = await _client
          .delete(
            _uri('/api/links/$linkId'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        'No se pudo desvincular (${res.statusCode}).',
        statusCode: res.statusCode,
      );
    }
  }

  Future<Map<String, dynamic>> createWorkout({
    required String token,
    required String name,
    required List<Map<String, dynamic>> exercises,
    String? programId,
  }) {
    return _post('/api/workouts', {
      'name': name,
      'exercises': exercises,
      'program_id': ?programId,
    }, token: token);
  }

  // ── Programas ─────────────────────────────────────────────────────────

  /// Mis programas (el activo primero) con sus entrenamientos.
  Future<List<dynamic>> fetchPrograms({required String token}) {
    return _getList('/api/programs', token: token);
  }

  /// `body`: name, color, icon, cycles, activate y days (cada uno con
  /// id opcional, name y exercises).
  Future<Map<String, dynamic>> createProgram({
    required String token,
    required Map<String, dynamic> body,
  }) => _post('/api/programs', body, token: token);

  Future<Map<String, dynamic>> updateProgram({
    required String token,
    required String programId,
    required Map<String, dynamic> body,
  }) => _put('/api/programs/$programId', body, token: token);

  Future<Map<String, dynamic>> activateProgram({
    required String token,
    required String programId,
  }) => _post('/api/programs/$programId/activate', const {}, token: token);

  Future<void> deleteProgram({
    required String token,
    required String programId,
  }) async {
    http.Response res;
    try {
      res = await _client
          .delete(
            _uri('/api/programs/$programId'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        'No se pudo eliminar el programa (${res.statusCode}).',
        statusCode: res.statusCode,
      );
    }
  }

  // ── Avisos ────────────────────────────────────────────────────────────

  /// `{ unread, items }`: mis últimos avisos.
  Future<Map<String, dynamic>> fetchNotifications({
    required String token,
  }) async {
    http.Response res;
    try {
      res = await _client
          .get(
            _uri('/api/notifications'),
            headers: {'Authorization': 'Bearer $token'},
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    }
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException('Error (${res.statusCode})');
    }
    try {
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw const ApiException('Respuesta inválida del servidor.');
    }
  }

  Future<Map<String, dynamic>> markNotificationsRead({required String token}) =>
      _post('/api/notifications', const {}, token: token);

  Future<List<dynamic>> fetchWorkouts({required String token}) {
    return _getList('/api/workouts', token: token);
  }

  Future<Map<String, dynamic>> createUserWorkout({
    required String token,
    int? duration,
    String? note,
    String? workoutId,
    required List<Map<String, dynamic>> sets,
  }) {
    return _post('/api/user_workouts', {
      // Con el entrenamiento, el servidor guarda programa y ciclo en la sesión.
      'workout_id': ?workoutId,
      'duration': duration,
      'note': note,
      'sets': sets,
    }, token: token);
  }

  Future<Map<String, dynamic>> _put(
    String path,
    Map<String, dynamic> body, {
    String? token,
  }) async {
    http.Response res;
    try {
      res = await _client
          .put(
            _uri(path),
            headers: {
              'Content-Type': 'application/json',
              if (token != null) 'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    }

    final Map<String, dynamic> decoded;
    try {
      decoded = res.body.isEmpty
          ? <String, dynamic>{}
          : jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw const ApiException('Respuesta inválida del servidor.');
    }

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        decoded['error'] as String? ?? 'Error (${res.statusCode})',
        statusCode: res.statusCode,
      );
    }
    return decoded;
  }

  Future<Map<String, dynamic>> put(
    String path, {
    required Map<String, dynamic> body,
    String? token,
  }) {
    return _put(path, body, token: token);
  }

  Future<Map<String, dynamic>> reorderWorkouts({
    required String token,
    required List<String> workoutIds,
  }) {
    return _put('/api/workouts/reorder', {
      'workoutIds': workoutIds,
    }, token: token);
  }

  Future<List<dynamic>> fetchUserWorkouts({required String token}) {
    return _getList('/api/user_workouts', token: token);
  }

  Future<Map<String, dynamic>> fetchNutrition({
    required String token,
    String? date,
  }) async {
    final path = date == null ? '/api/nutrition' : '/api/nutrition?date=$date';
    final res = await _client.get(
      _uri(path),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw const ApiException('No se pudo cargar la nutrición.');
    }
    try {
      return jsonDecode(res.body) as Map<String, dynamic>;
    } catch (_) {
      throw const ApiException('Respuesta inválida del servidor.');
    }
  }

  Future<List<dynamic>> fetchNutritionRange({
    required String token,
    required String from,
    required String to,
  }) async {
    final res = await _client.get(
      _uri('/api/nutrition?from=$from&to=$to'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw const ApiException('No se pudo cargar la nutrición.');
    }
    try {
      return jsonDecode(res.body) as List<dynamic>;
    } catch (_) {
      throw const ApiException('Respuesta inválida del servidor.');
    }
  }

  Future<Map<String, dynamic>> addNutritionItems({
    required String token,
    required List<Map<String, dynamic>> items,
    String? date,
  }) {
    return _post('/api/nutrition', {
      'items': items,
      'date': ?date,
    }, token: token);
  }

  Future<Map<String, dynamic>> patchNutritionItem({
    required Map<String, dynamic> body,
    required String token,
  }) async {
    http.Response res;
    try {
      res = await _client
          .patch(
            _uri('/api/nutrition'),
            headers: {
              'Content-Type': 'application/json',
              'Authorization': 'Bearer $token',
            },
            body: jsonEncode(body),
          )
          .timeout(const Duration(seconds: 15));
    } catch (_) {
      throw const ApiException(
        'No se pudo conectar con el servidor. Verifica tu conexión.',
      );
    }
    final decoded = jsonDecode(res.body.isEmpty ? '{}' : res.body);
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw ApiException(
        decoded is Map<String, dynamic>
            ? decoded['error'] as String? ?? 'Error (${res.statusCode})'
            : 'Error (${res.statusCode})',
      );
    }
    return decoded as Map<String, dynamic>;
  }

  Future<void> deleteNutritionItem({
    required String token,
    required String date,
    required String itemId,
  }) async {
    final res = await _client.delete(
      _uri('/api/nutrition?date=$date&itemId=$itemId'),
      headers: {'Authorization': 'Bearer $token'},
    );
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw const ApiException('No se pudo eliminar el alimento.');
    }
  }
}
