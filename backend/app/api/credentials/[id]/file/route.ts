import { NextRequest, NextResponse } from "next/server";
import { readableCredential } from "@/lib/credentials";
import { connectDB } from "@/lib/db";
import { authUser } from "@/lib/requestAuth";

/**
 * GET /api/credentials/:id/file → el archivo de una credencial. Lo ve el
 * profesional dueño y sus pacientes (vínculo pendiente o activo). Pide el JWT
 * en el header, así que el cliente lo descarga y lo abre como blob.
 */
export async function GET(req: NextRequest, { params }: { params: Promise<{ id: string }> }) {
  const user = authUser(req);
  if (!user) return NextResponse.json({ error: "Unauthorized" }, { status: 401 });
  await connectDB();
  const doc = await readableCredential(user.userId, (await params).id);
  // 404 también si no tiene permiso: no revela que el documento existe.
  if (!doc) return NextResponse.json({ error: "No encontramos ese documento." }, { status: 404 });
  return new NextResponse(new Uint8Array(doc.data), {
    headers: {
      "Content-Type": doc.mime,
      "Content-Length": String(doc.size),
      "Content-Disposition": `inline; filename*=UTF-8''${encodeURIComponent(doc.filename)}`,
      "X-Content-Type-Options": "nosniff",
      "Cache-Control": "private, no-store",
    },
  });
}
