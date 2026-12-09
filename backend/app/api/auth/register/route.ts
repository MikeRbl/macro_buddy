import { NextRequest, NextResponse } from "next/server";
import { connectDB } from "@/lib/db";
import User from "@/models/User";
import { hashPassword } from "@/lib/auth";
import { sessionBody } from "@/lib/session";
import { issueVerificationCode, verificationEnabled } from "@/lib/emailVerification";
import { parseProfessionalProfile } from "@/lib/coach";
import { LEGAL_VERSION } from "@/lib/legal";
import { passwordPolicyError } from "@/lib/passwordPolicy";
import { EMAIL_TAKEN, USERNAME_TAKEN, findTaken } from "@/lib/availability";

const PROFESSIONAL_ERROR =
  "professional.displayName and a valid professional.specialty are required";

const EMAIL_REGEX = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;

const GENDERS = ["male", "female", "other", "prefer_not_to_say"] as const;
type Gender = (typeof GENDERS)[number];

function parseGender(value: unknown): Gender | undefined {
  return typeof value === "string" &&
    (GENDERS as readonly string[]).includes(value)
    ? (value as Gender)
    : undefined;
}

export async function POST(req: NextRequest) {
  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return NextResponse.json(
      { error: "Invalid JSON body" },
      { status: 400 }
    );
  }

  const username = String(body.username ?? "").trim();
  const email = String(body.email ?? "").trim().toLowerCase();
  const password = String(body.password ?? "");
  const fullName = String(body.full_name ?? "").trim();

  if (!username || !email || !password) {
    return NextResponse.json(
      { error: "username, email and password are required" },
      { status: 400 }
    );
  }
  if (username.length < 3) {
    return NextResponse.json(
      { error: "username must be at least 3 characters" },
      { status: 400 }
    );
  }
  if (!EMAIL_REGEX.test(email)) {
    return NextResponse.json({ error: "Invalid email format" }, { status: 400 });
  }
  const passwordError = passwordPolicyError(password, { username, email });
  if (passwordError) {
    return NextResponse.json({ error: passwordError }, { status: 400 });
  }

  // Datos corporales: peso y estatura obligatorios, grasa corporal opcional.
  const weight = Number(body.weight);
  const height = Number(body.height);
  if (!(weight >= 20 && weight <= 400) || !(height >= 80 && height <= 260)) {
    return NextResponse.json(
      { error: "Escribe un peso (20–400 kg) y una estatura (80–260 cm) válidos." },
      { status: 400 }
    );
  }
  let bodyFat: number | undefined;
  if (body.body_fat != null && body.body_fat !== "") {
    bodyFat = Number(body.body_fat);
    if (!(bodyFat >= 2 && bodyFat <= 70)) {
      return NextResponse.json(
        { error: "El porcentaje de grasa corporal debe estar entre 2 y 70." },
        { status: 400 }
      );
    }
  }
  // Aviso de privacidad + Términos (versión vigente) y consentimiento expreso
  // para datos sensibles de salud. La app manda ambos al marcar las casillas.
  if (body.accepted_legal_version !== LEGAL_VERSION || body.sensitive_data_consent !== true) {
    return NextResponse.json(
      {
        error:
          "Debes aceptar los Términos y condiciones, el Aviso de privacidad y el tratamiento de tus datos de salud para crear tu cuenta.",
        legalVersion: LEGAL_VERSION,
      },
      { status: 400 }
    );
  }

  // Alta de profesional: `professional: { displayName, specialty, licenseId? }`.
  const professionalProfile = parseProfessionalProfile(body.professional);
  if (professionalProfile === null) {
    return NextResponse.json({ error: PROFESSIONAL_ERROR }, { status: 400 });
  }

  await connectDB();

  const taken = await findTaken(username, email);
  if (taken.username || taken.email) {
    return NextResponse.json(
      { error: taken.username ? USERNAME_TAKEN : EMAIL_TAKEN },
      { status: 409 }
    );
  }

  const passwordHash = await hashPassword(password);
  const mustVerify = verificationEnabled();
  const acceptedAt = new Date();
  const user = new User({
    username,
    email,
    full_name: fullName || undefined,
    password_hash: passwordHash,
    email_verified: !mustVerify,
    weight,
    height,
    body_fat: bodyFat,
    weight_logs: [{ date: new Date().toISOString().slice(0, 10), weight }],
    gender: parseGender(body.gender),
    role: professionalProfile ? "professional" : "user",
    professional_profile: professionalProfile,
    legal_acceptance: {
      version: LEGAL_VERSION,
      terms_accepted_at: acceptedAt,
      privacy_accepted_at: acceptedAt,
      sensitive_data_consent_at: acceptedAt,
    },
  });
  if (mustVerify) {
    try {
      await issueVerificationCode(user);
    } catch (err) {
      // La cuenta se crea igual; desde la app se puede pedir otro código.
      console.error("[register] no se pudo enviar el código de verificación", err);
    }
  }
  await user.save();

  return NextResponse.json(sessionBody(user), { status: 201 });
}
