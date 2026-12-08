import { NextRequest, NextResponse } from "next/server";
import { connectDB } from "@/lib/db";
import User from "@/models/User";
import { authUser } from "@/lib/requestAuth";
import { issueVerificationCode, resendWaitSeconds } from "@/lib/emailVerification";

/** POST /api/auth/resend-verification → manda un código nuevo (1 por minuto). */
export async function POST(req: NextRequest) {
  const me = authUser(req);
  if (!me) return NextResponse.json({ error: "Unauthorized" }, { status: 401 });

  await connectDB();
  const user = await User.findById(me.userId);
  if (!user) return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  if (user.email_verified !== false) return NextResponse.json({ ok: true, alreadyVerified: true });

  const wait = resendWaitSeconds(user);
  if (wait > 0) {
    return NextResponse.json(
      { error: `Espera ${wait} s para pedir otro código.`, retryAfter: wait },
      { status: 429 }
    );
  }
  try {
    await issueVerificationCode(user);
  } catch (err) {
    console.error("[resend-verification]", err);
    return NextResponse.json(
      { error: "No se pudo enviar el correo. Intenta más tarde." },
      { status: 502 }
    );
  }
  await user.save();
  return NextResponse.json({ ok: true });
}
