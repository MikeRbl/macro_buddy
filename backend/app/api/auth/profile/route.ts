import { NextRequest, NextResponse } from "next/server";
import { connectDB } from "@/lib/db";
import User from "@/models/User";
import { verifyToken, hashPassword, verifyPassword } from "@/lib/auth";
import { parseProfessionalProfile, patientLocks } from "@/lib/coach";
import { publicUser } from "@/lib/publicUser";
import { passwordPolicyError } from "@/lib/passwordPolicy";
import { USERNAME_TAKEN, findTaken } from "@/lib/availability";

const GENDERS = ["male", "female", "other", "prefer_not_to_say"] as const;
type Gender = (typeof GENDERS)[number];

/** GET /api/auth/profile → el usuario de la sesión, con datos al día. */
export async function GET(req: NextRequest) {
  const auth = req.headers.get("authorization") ?? "";
  let userId: string;
  try {
    userId = verifyToken(auth.startsWith("Bearer ") ? auth.slice(7) : "").userId;
  } catch {
    return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  }
  await connectDB();
  const user = await User.findById(userId);
  if (!user) return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  return NextResponse.json({ user: publicUser(user) });
}

export async function PATCH(req: NextRequest) {
  const auth = req.headers.get("authorization") ?? "";
  const token = auth.startsWith("Bearer ") ? auth.slice(7) : null;
  if (!token) {
    return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  }

  let payload: { userId: string };
  try {
    payload = verifyToken(token);
  } catch {
    return NextResponse.json({ error: "Invalid token" }, { status: 401 });
  }

  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return NextResponse.json({ error: "Invalid JSON body" }, { status: 400 });
  }

  await connectDB();
  const user = await User.findById(payload.userId);
  if (!user) {
    return NextResponse.json({ error: "User not found" }, { status: 404 });
  }

  if (typeof body.full_name === "string") {
    user.full_name = body.full_name.trim();
  }
  if (body.weight != null) {
    user.weight = Number(body.weight);
    // Historial de peso: upsert del día natural actual.
    const today = new Date().toISOString().slice(0, 10);
    const logs = user.weight_logs as Array<{ date: string; weight: number }>;
    const existing = logs.find((l) => l.date === today);
    if (existing) {
      existing.weight = Number(body.weight);
    } else {
      logs.push({ date: today, weight: Number(body.weight) });
    }
    if (logs.length > 365) logs.splice(0, logs.length - 365);
  }
  if (body.height != null) user.height = Number(body.height);
  if (body.bodyFat != null) user.body_fat = Number(body.bodyFat);
  if (
    typeof body.gender === "string" &&
    (GENDERS as readonly string[]).includes(body.gender)
  ) {
    user.gender = body.gender as Gender;
  }

  // Con un profesional vinculado que fija macros, el paciente no los edita.
  const macroFields = [
    "targetCalories",
    "targetProtein",
    "targetCarbs",
    "targetFats",
  ] as const;
  if (
    macroFields.some((f) => body[f] != null) &&
    (await patientLocks(user._id)).macros
  ) {
    return NextResponse.json(
      { error: "Macros are locked while guided mode is active" },
      { status: 403 }
    );
  }
  if (body.targetCalories != null) user.target_calories = Number(body.targetCalories);
  if (body.targetProtein != null) user.target_protein = Number(body.targetProtein);
  if (body.targetCarbs != null) user.target_carbs = Number(body.targetCarbs);
  if (body.targetFats != null) user.target_fats = Number(body.targetFats);
  // "Validarme como profesional" desde el perfil de la app.
  // shortcut: sin verificación de cédula, cualquiera puede marcarse; agrega
  // revisión manual antes de usarlo fuera del proyecto escolar.
  const professional = parseProfessionalProfile(body.professional);
  if (professional === null) {
    return NextResponse.json(
      { error: "Escribe tu nombre profesional y elige una especialidad." },
      { status: 400 }
    );
  }
  if (professional) {
    user.role = "professional";
    user.professional_profile = professional;
  }
  // `isGuidedMode` del cliente se ignora: lo decide el vínculo con el profesional.

  if (typeof body.username === "string" && body.username.trim()) {
    const username = body.username.trim();
    if (username !== user.username) {
      const taken = await findTaken(username, "", user._id);
      if (taken.username) {
        return NextResponse.json(
          { error: USERNAME_TAKEN },
          { status: 409 }
        );
      }
      user.username = username;
    }
  }

  const newPassword = body.newPassword;
  if (typeof newPassword === "string" && newPassword) {
    const currentPassword =
      typeof body.currentPassword === "string" ? body.currentPassword : "";
    const passwordError = passwordPolicyError(newPassword, {
      username: user.username,
      email: user.email,
    });
    if (passwordError) {
      return NextResponse.json({ error: passwordError }, { status: 400 });
    }
    // Las cuentas creadas con Google no tienen contraseña: la crean aquí.
    const valid =
      !user.password_hash ||
      (await verifyPassword(currentPassword, user.password_hash));
    if (!valid) {
      return NextResponse.json(
        { error: "Current password is incorrect" },
        { status: 400 }
      );
    }
    user.password_hash = await hashPassword(newPassword);
  }

  await user.save();

  return NextResponse.json({
    user: publicUser(user),
  });
}