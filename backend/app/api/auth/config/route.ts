import { NextResponse } from "next/server";
import { googleClientIds } from "@/lib/google";
import { verificationEnabled } from "@/lib/emailVerification";

/**
 * GET /api/auth/config → datos públicos que la app y la web necesitan antes
 * de iniciar sesión. Así el ID de cliente de Google se cambia en el .env del
 * backend sin recompilar la app.
 */
export async function GET() {
  return NextResponse.json({
    googleClientId: googleClientIds()[0] ?? null,
    emailVerification: verificationEnabled(),
  });
}
