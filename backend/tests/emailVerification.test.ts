// Pruebas del código de verificación de correo (sin Mongo ni SMTP).
import assert from "node:assert/strict";
import { test } from "node:test";
import {
  checkVerificationCode,
  issueVerificationCode,
  resendWaitSeconds,
} from "../lib/emailVerification";
import { publicUser } from "../lib/publicUser";

type Pending = {
  email: string;
  email_verified?: boolean | null;
  email_verification?: {
    code_hash?: string | null;
    expires_at?: Date | null;
    sent_at?: Date | null;
    attempts?: number | null;
  } | null;
};

async function issued(): Promise<{ user: Pending; code: string }> {
  const user: Pending = { email: "ana@example.com", email_verified: false };
  const logs: string[] = [];
  const original = console.log;
  console.log = (msg: string) => logs.push(msg);
  try {
    await issueVerificationCode(user); // sin SMTP_HOST se imprime en consola
  } finally {
    console.log = original;
  }
  const code = /\b(\d{6})\b/.exec(logs.join("\n"))?.[1];
  assert.ok(code, "el código aparece en el log de desarrollo");
  return { user, code };
}

test("el código correcto verifica el correo y borra el pendiente", async () => {
  const { user, code } = await issued();
  assert.notEqual(user.email_verification?.code_hash, code, "no se guarda en claro");
  assert.equal(checkVerificationCode(user, code), "ok");
  assert.equal(user.email_verified, true);
  assert.equal(user.email_verification, null);
});

test("un código incorrecto suma intento y bloquea a los 5", async () => {
  const { user, code } = await issued();
  const wrong = code === "000000" ? "111111" : "000000";
  for (let i = 0; i < 5; i++) assert.equal(checkVerificationCode(user, wrong), "invalid");
  assert.equal(checkVerificationCode(user, code), "too_many");
  assert.equal(user.email_verified, false);
});

test("un código vencido no sirve", async () => {
  const { user, code } = await issued();
  user.email_verification!.expires_at = new Date(Date.now() - 1000);
  assert.equal(checkVerificationCode(user, code), "expired");
});

test("reenviar espera un minuto", async () => {
  const { user } = await issued();
  assert.ok(resendWaitSeconds(user) > 55);
  user.email_verification!.sent_at = new Date(Date.now() - 61_000);
  assert.equal(resendWaitSeconds(user), 0);
});

test("cuentas viejas sin el campo cuentan como verificadas", () => {
  const base = { _id: "1", username: "u", email: "u@x.com" };
  assert.equal(publicUser(base).emailVerified, true);
  assert.equal(publicUser({ ...base, email_verified: false }).emailVerified, false);
  assert.equal(publicUser(base).hasPassword, false);
});
