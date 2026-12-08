import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../core/api/api_client.dart';
import '../../theme/app_theme.dart';
import 'auth_controller.dart';
import 'google_button_stub.dart'
    if (dart.library.js_interop) 'google_button_web.dart';

/// Inicio de sesión con Google.
///
/// El ID de cliente OAuth ("Aplicación web") sale del backend
/// (`GET /api/auth/config`, variable `GOOGLE_CLIENT_IDS`) o de
/// `--dart-define=GOOGLE_WEB_CLIENT_ID=...`. Sin él, el botón no aparece.
/// En Android ese ID va como `serverClientId`; además hace falta un cliente
/// "Android" en Google Cloud con el paquete y la huella SHA-1 de la firma.
class _GoogleAuth {
  static Future<bool>? _ready;

  static bool get platformSupported =>
      kIsWeb || defaultTargetPlatform == TargetPlatform.android;

  static Future<bool> ensureReady(ApiClient api) {
    return _ready ??= _init(api).then((ok) {
      if (!ok) _ready = null; // se reintenta si luego cambia el servidor
      return ok;
    });
  }

  static Future<bool> _init(ApiClient api) async {
    if (!platformSupported) return false;
    var clientId = const String.fromEnvironment('GOOGLE_WEB_CLIENT_ID');
    if (clientId.isEmpty) {
      clientId = (await api.authConfig())['googleClientId'] as String? ?? '';
    }
    if (clientId.isEmpty) return false;
    try {
      await GoogleSignIn.instance.initialize(
        clientId: kIsWeb ? clientId : null,
        serverClientId: kIsWeb ? null : clientId,
      );
      return true;
    } catch (e) {
      debugPrint('[google] initialize falló: $e');
      return false;
    }
  }
}

/// Cierra la sesión de Google para que la próxima vez deje elegir cuenta.
Future<void> signOutGoogle() async {
  if (_GoogleAuth._ready == null) return;
  try {
    await GoogleSignIn.instance.signOut();
  } catch (_) {}
}

/// "Continuar con Google". Crea la cuenta si el correo no existe.
class GoogleSignInButton extends ConsumerStatefulWidget {
  const GoogleSignInButton({super.key});

  @override
  ConsumerState<GoogleSignInButton> createState() => _GoogleSignInButtonState();
}

class _GoogleSignInButtonState extends ConsumerState<GoogleSignInButton> {
  bool _available = false;
  StreamSubscription<GoogleSignInAuthenticationEvent>? _sub;

  @override
  void initState() {
    super.initState();
    _setup();
  }

  Future<void> _setup() async {
    final ok = await _GoogleAuth.ensureReady(ref.read(apiClientProvider));
    if (!mounted || !ok) return;
    if (kIsWeb) {
      // En web el botón oficial avisa por este stream.
      _sub = GoogleSignIn.instance.authenticationEvents.listen((event) {
        if (event is GoogleSignInAuthenticationEventSignIn) {
          _finish(event.user);
        }
      }, onError: (Object e) => _fail(e));
    }
    setState(() => _available = true);
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }

  Future<void> _tapAndroid() async {
    try {
      final account = await GoogleSignIn.instance.authenticate();
      await _finish(account);
    } catch (e) {
      _fail(e);
    }
  }

  Future<void> _finish(GoogleSignInAccount account) async {
    final idToken = account.authentication.idToken;
    final auth = ref.read(authControllerProvider.notifier);
    if (idToken == null) {
      auth.showError('Google no devolvió tu identidad. Intenta de nuevo.');
      return;
    }
    await auth.loginWithGoogle(idToken);
  }

  void _fail(Object e) {
    if (e is GoogleSignInException &&
        (e.code == GoogleSignInExceptionCode.canceled ||
            e.code == GoogleSignInExceptionCode.interrupted)) {
      return; // el usuario cerró la ventana
    }
    debugPrint('[google] $e');
    ref
        .read(authControllerProvider.notifier)
        .showError('No se pudo iniciar sesión con Google.');
  }

  @override
  Widget build(BuildContext context) {
    if (!_available) return const SizedBox.shrink();
    final c = ThemeColors.of(context);
    final isLoading = ref.watch(
      authControllerProvider.select((s) => s.isLoading),
    );

    final button = kIsWeb
        ? Center(child: renderGoogleButton())
        : OutlinedButton.icon(
            onPressed: isLoading ? null : _tapAndroid,
            style: OutlinedButton.styleFrom(
              minimumSize: const Size.fromHeight(52),
              foregroundColor: c.textPrimary,
              side: BorderSide(color: c.textSecondary.withValues(alpha: 0.4)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const _GoogleG(),
            label: const Text(
              'Continuar con Google',
              style: TextStyle(fontWeight: FontWeight.w600),
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(child: Divider(color: c.input)),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text(
                'o',
                style: TextStyle(color: c.textSecondary, fontSize: 13),
              ),
            ),
            Expanded(child: Divider(color: c.input)),
          ],
        ),
        const SizedBox(height: 16),
        button,
      ],
    );
  }
}

/// "G" de Google dibujada (sin assets extra).
class _GoogleG extends StatelessWidget {
  const _GoogleG();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 22,
      height: 22,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
      ),
      child: const Text(
        'G',
        style: TextStyle(
          color: Color(0xFF4285F4),
          fontWeight: FontWeight.w800,
          fontSize: 14,
          height: 1,
        ),
      ),
    );
  }
}
