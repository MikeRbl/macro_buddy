// Política de contraseña segura. La app (lib/core/validation/password_policy.dart)
// aplica las mismas reglas para avisar antes de enviar; aquí es la que manda.

export const PASSWORD_MIN_LENGTH = 8;

const COMMON = [
  "password", "contraseña", "contrasena", "qwerty", "asdfgh", "zxcvbn",
  "macrobuddy", "admin", "letmein", "welcome", "iloveyou", "abc123",
];

/** true si hay 4+ caracteres seguidos en secuencia (1234, abcd, 4321) o repetidos (aaaa). */
export function hasObviousSequence(password: string): boolean {
  const s = password.toLowerCase();
  let up = 1, down = 1, same = 1;
  for (let i = 1; i < s.length; i++) {
    const d = s.charCodeAt(i) - s.charCodeAt(i - 1);
    up = d === 1 ? up + 1 : 1;
    down = d === -1 ? down + 1 : 1;
    same = d === 0 ? same + 1 : 1;
    if (up >= 4 || down >= 4 || same >= 4) return true;
  }
  return false;
}

/** Devuelve el mensaje de error en español, o null si la contraseña es válida. */
export function passwordPolicyError(
  password: string,
  ctx: { username?: string; email?: string } = {}
): string | null {
  if (password.length < PASSWORD_MIN_LENGTH)
    return `La contraseña debe tener al menos ${PASSWORD_MIN_LENGTH} caracteres.`;
  if (!/[a-z]/.test(password) || !/[A-Z]/.test(password) || !/\d/.test(password))
    return "La contraseña debe incluir al menos una mayúscula, una minúscula y un número.";
  if (hasObviousSequence(password))
    return "La contraseña no puede tener secuencias obvias como 1234, abcd o aaaa.";
  const lower = password.toLowerCase();
  if (COMMON.some((w) => lower.includes(w)))
    return "La contraseña es demasiado común. Elige otra.";
  const user = ctx.username?.trim().toLowerCase();
  const local = ctx.email?.split("@")[0]?.trim().toLowerCase();
  if ((user && user.length >= 3 && lower.includes(user)) || (local && local.length >= 3 && lower.includes(local)))
    return "La contraseña no puede contener tu nombre de usuario o tu correo.";
  return null;
}
