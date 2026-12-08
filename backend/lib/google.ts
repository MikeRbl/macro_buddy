import { OAuth2Client } from "google-auth-library";

/**
 * IDs de cliente OAuth de Google aceptados (separados por coma) en
 * `GOOGLE_CLIENT_IDS`. El primero debe ser el cliente "Aplicación web": la
 * app Android lo usa como `serverClientId` y la web como `clientId`, así que
 * los tokens de ambas llegan con ese `aud`.
 */
export function googleClientIds(): string[] {
  return (process.env.GOOGLE_CLIENT_IDS ?? "")
    .split(",")
    .map((s) => s.trim())
    .filter(Boolean);
}

const client = new OAuth2Client();

export interface GoogleIdentity {
  sub: string;
  email: string;
  emailVerified: boolean;
  name?: string;
}

/** Valida la firma, el emisor, la caducidad y el `aud` del ID token. */
export async function verifyGoogleIdToken(idToken: string): Promise<GoogleIdentity | null> {
  const audience = googleClientIds();
  if (!audience.length) return null;
  try {
    const ticket = await client.verifyIdToken({ idToken, audience });
    const p = ticket.getPayload();
    if (!p?.sub || !p.email) return null;
    return {
      sub: p.sub,
      email: p.email.toLowerCase(),
      emailVerified: p.email_verified === true,
      name: p.name,
    };
  } catch {
    return null;
  }
}
