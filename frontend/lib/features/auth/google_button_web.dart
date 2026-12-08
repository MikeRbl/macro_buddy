import 'package:flutter/widgets.dart';
import 'package:google_sign_in_web/web_only.dart' as web;

/// Botón oficial de Google (en web el inicio de sesión debe salir de él).
Widget renderGoogleButton() => web.renderButton(
  configuration: web.GSIButtonConfiguration(
    theme: web.GSIButtonTheme.filledBlack,
    size: web.GSIButtonSize.large,
    shape: web.GSIButtonShape.pill,
    text: web.GSIButtonText.continueWith,
    minimumWidth: 320,
    locale: 'es',
  ),
);
