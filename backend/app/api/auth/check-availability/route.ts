import { NextRequest, NextResponse } from "next/server";
import { connectDB } from "@/lib/db";
import { EMAIL_TAKEN, USERNAME_TAKEN, findTaken } from "@/lib/availability";

// Paso 1 del registro: avisa si el usuario o el correo ya están ocupados
// antes de pedir los datos corporales.
export async function POST(req: NextRequest) {
  let body: Record<string, unknown>;
  try {
    body = await req.json();
  } catch {
    return NextResponse.json({ error: "Invalid JSON body" }, { status: 400 });
  }
  const username = String(body.username ?? "").trim();
  const email = String(body.email ?? "").trim().toLowerCase();
  if (!username && !email) {
    return NextResponse.json({ error: "username or email is required" }, { status: 400 });
  }
  await connectDB();
  const taken = await findTaken(username, email);
  return NextResponse.json({
    usernameAvailable: !taken.username,
    emailAvailable: !taken.email,
    error: taken.username ? USERNAME_TAKEN : taken.email ? EMAIL_TAKEN : null,
  });
}
