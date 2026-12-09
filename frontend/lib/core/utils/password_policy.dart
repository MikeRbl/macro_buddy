// Política de contraseña segura. Mismas reglas que el backend
// (backend/lib/passwordPolicy.ts), que es quien tiene la última palabra.

const int kPasswordMinLength = 8;

const _common = [
  'password',
  'contraseña',
  'contrasena',
  'qwerty',
  'asdfgh',
  'zxcvbn',
  'macrobuddy',
  'admin',
  'letmein',
  'welcome',
  'iloveyou',
  'abc123',
];

/// true si hay 4+ caracteres seguidos en secuencia (1234, abcd, 4321) o
/// repetidos (aaaa).
bool hasObviousSequence(String password) {
  final s = password.toLowerCase().codeUnits;
  var up = 1, down = 1, same = 1;
  for (var i = 1; i < s.length; i++) {
    final d = s[i] - s[i - 1];
    up = d == 1 ? up + 1 : 1;
    down = d == -1 ? down + 1 : 1;
    same = d == 0 ? same + 1 : 1;
    if (up >= 4 || down >= 4 || same >= 4) return true;
  }
  return false;
}

/// Requisitos que se muestran en vivo bajo el campo de contraseña.
List<({String label, bool ok})> passwordRequirements(String password) => [
  (
    label: 'Al menos $kPasswordMinLength caracteres',
    ok: password.length >= kPasswordMinLength,
  ),
  (
    label: 'Una mayúscula y una minúscula',
    ok:
        RegExp('[A-Z]').hasMatch(password) &&
        RegExp('[a-z]').hasMatch(password),
  ),
  (label: 'Al menos un número', ok: RegExp(r'\d').hasMatch(password)),
  (
    label: 'Sin secuencias como 1234, abcd o aaaa',
    ok: password.isNotEmpty && !hasObviousSequence(password),
  ),
];

/// Mensaje de error en español, o null si la contraseña es válida.
String? passwordPolicyError(
  String password, {
  String? username,
  String? email,
}) {
  if (password.length < kPasswordMinLength) {
    return 'La contraseña debe tener al menos $kPasswordMinLength caracteres.';
  }
  if (!RegExp('[a-z]').hasMatch(password) ||
      !RegExp('[A-Z]').hasMatch(password) ||
      !RegExp(r'\d').hasMatch(password)) {
    return 'La contraseña debe incluir al menos una mayúscula, una minúscula '
        'y un número.';
  }
  if (hasObviousSequence(password)) {
    return 'La contraseña no puede tener secuencias obvias como 1234, abcd o '
        'aaaa.';
  }
  final lower = password.toLowerCase();
  if (_common.any(lower.contains)) {
    return 'La contraseña es demasiado común. Elige otra.';
  }
  final user = username?.trim().toLowerCase() ?? '';
  final local = (email ?? '').split('@').first.trim().toLowerCase();
  if ((user.length >= 3 && lower.contains(user)) ||
      (local.length >= 3 && lower.contains(local))) {
    return 'La contraseña no puede contener tu nombre de usuario o tu correo.';
  }
  return null;
}
