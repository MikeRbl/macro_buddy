import { NextRequest, NextResponse } from "next/server";
import { connectDB } from "@/lib/db";
import User from "@/models/User";
import { authUser } from "@/lib/requestAuth";
import { checkVerificationCode } from "@/lib/emailVerification";
import { publicUser } from "@/lib/publicUser";

const MESSAGES = {
  invalid: "El código no es correcto.",
  expired: "El código venció. Pide uno nuevo.",
  too_many: "Demasiados intentos. Pide un código nuevo.",
} as const;

/** POST /api/auth/verify-email `{ code }` → marca el correo como verificado. */
export async function POST(req: NextRequest) {
  const me = authUser(req);
  if (!me) return NextResponse.json({ error: "Unauthorized" }, { status: 401 });

  const body = (await req.json().catch(() => ({}))) as { code?: unknown };
  const code = String(body.code ?? "").trim();
  if (!/^\d{6}$/.test(code)) {
    return NextResponse.json({ error: "Escribe el código de 6 dígitos." }, { status: 400 });
  }

  await connectDB();
  const user = await User.findById(me.userId);
  if (!user) return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  if (user.email_verified === false) {
    const result = checkVerificationCode(user, code);
    await user.save();
    if (result !== "ok") {
      return NextResponse.json({ error: MESSAGES[result] }, { status: 400 });
    }
  }
  return NextResponse.json({ user: publicUser(user) });
}
