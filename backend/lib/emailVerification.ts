import crypto from "crypto";
import { sendMail } from "@/lib/mailer";

const CODE_TTL_MS = 15 * 60 * 1000;
const RESEND_COOLDOWN_MS = 60 * 1000;
const MAX_ATTEMPTS = 5;

/**
 * Verificación de correo con un código de 6 dígitos.
 * `EMAIL_VERIFICATION=off` en el .env la desactiva: las cuentas nuevas
 * nacen verificadas (útil para una demo sin SMTP).
 */
export function verificationEnabled(): boolean {
  return (process.env.EMAIL_VERIFICATION ?? "on").toLowerCase() !== "off";
}

function hashCode(code: string): string {
  return crypto.createHash("sha256").update(code).digest("hex");
}

interface VerifiableUser {
  email: string;
  email_verified?: boolean | null;
  email_verification?: {
    code_hash?: string | null;
    expires_at?: Date | null;
    sent_at?: Date | null;
    attempts?: number | null;
  } | null;
}

/** Segundos que faltan para poder reenviar, o 0 si ya se puede. */
export function resendWaitSeconds(user: VerifiableUser): number {
  const sent = user.email_verification?.sent_at?.getTime();
  if (!sent) return 0;
  return Math.max(0, Math.ceil((sent + RESEND_COOLDOWN_MS - Date.now()) / 1000));
}

/** Genera un código nuevo, lo guarda en `user` (sin salvar) y lo manda. */
export async function issueVerificationCode(user: VerifiableUser): Promise<void> {
  const code = crypto.randomInt(0, 1_000_000).toString().padStart(6, "0");
  const now = new Date();
  user.email_verification = {
    code_hash: hashCode(code),
    expires_at: new Date(now.getTime() + CODE_TTL_MS),
    sent_at: now,
    attempts: 0,
  };
  await sendMail(
    user.email,
    `Tu código de MacroBuddy: ${code}`,
    `Tu código para verificar tu correo en MacroBuddy es ${code}.\n\n` +
      `Vence en 15 minutos. Si no creaste una cuenta, ignora este correo.`,
    `<p>Tu código para verificar tu correo en <b>MacroBuddy</b> es:</p>` +
      `<p style="font-size:28px;font-weight:700;letter-spacing:6px">${code}</p>` +
      `<p>Vence en 15 minutos. Si no creaste una cuenta, ignora este correo.</p>`
  );
}

export type CheckResult = "ok" | "invalid" | "expired" | "too_many";

/** Revisa el código; si es correcto marca el correo como verificado (sin salvar). */
export function checkVerificationCode(user: VerifiableUser, code: string): CheckResult {
  const pending = user.email_verification;
  if (!pending?.code_hash || !pending.expires_at) return "expired";
  if ((pending.attempts ?? 0) >= MAX_ATTEMPTS) return "too_many";
  if (pending.expires_at.getTime() < Date.now()) return "expired";
  const given = Buffer.from(hashCode(code.trim()));
  const expected = Buffer.from(pending.code_hash);
  if (given.length !== expected.length || !crypto.timingSafeEqual(given, expected)) {
    pending.attempts = (pending.attempts ?? 0) + 1;
    return "invalid";
  }
  user.email_verified = true;
  user.email_verification = null;
  return "ok";
}
