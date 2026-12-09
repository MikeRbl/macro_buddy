import { NextRequest, NextResponse } from "next/server";
import { connectDB } from "@/lib/db";
import User from "@/models/User";
import { googleClientIds, verifyGoogleIdToken } from "@/lib/google";
import { syncGuidedMode } from "@/lib/coach";
import { sessionBody } from "@/lib/session";

/** Nombre de usuario libre a partir del correo: "ana.lopez" → "ana.lopez2". */
async function freeUsername(email: string): Promise<string> {
  const base =
    email
      .split("@")[0]
      .replace(/[^a-zA-Z0-9._-]/g, "")
      .slice(0, 20) || "usuario";
  const padded = base.length < 3 ? `${base}mb` : base;
  for (let i = 0; i < 50; i++) {
    const candidate = i === 0 ? padded : `${padded}${i + 1}`;
    if (!(await User.exists({ username: candidate }))) return candidate;
  }
  return `${padded}${Date.now().toString(36)}`;
}

/**
 * POST /api/auth/google `{ idToken }` → inicia sesión o crea la cuenta.
 * Si ya existe una cuenta con ese correo, se le vincula Google.
 */
export async function POST(req: NextRequest) {
  if (!googleClientIds().length) {
    return NextResponse.json(
      { error: "El inicio de sesión con Google no está configurado en el servidor." },
      { status: 503 }
    );
  }
  const body = (await req.json().catch(() => ({}))) as { idToken?: unknown };
  const idToken = typeof body.idToken === "string" ? body.idToken : "";
  if (!idToken) {
    return NextResponse.json({ error: "idToken is required" }, { status: 400 });
  }

  const google = await verifyGoogleIdToken(idToken);
  if (!google) {
    return NextResponse.json({ error: "No se pudo validar tu cuenta de Google." }, { status: 401 });
  }
  if (!google.emailVerified) {
    return NextResponse.json(
      { error: "Tu cuenta de Google no tiene el correo verificado." },
      { status: 401 }
    );
  }

  await connectDB();
  let user = await User.findOne({ google_id: google.sub });
  let created = false;
  if (!user) {
    user = await User.findOne({ email: google.email });
    if (user) {
      // Google ya comprobó que el correo es suyo: se vincula y queda verificado.
      user.google_id = google.sub;
      user.email_verified = true;
      user.email_verification = null;
      await user.save();
    } else {
      user = await User.create({
        username: await freeUsername(google.email),
        email: google.email,
        full_name: google.name,
        google_id: google.sub,
        email_verified: true,
      });
      created = true;
    }
  }

  user.is_guided_mode = await syncGuidedMode(user._id);
  return NextResponse.json({ ...sessionBody(user), created }, { status: created ? 201 : 200 });
}
