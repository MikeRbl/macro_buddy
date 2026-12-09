import { NextResponse } from "next/server";
import { getLegalDoc } from "@/lib/legal";

/**
 * GET /api/legal/privacidad | /api/legal/terminos
 * Texto legal para la app móvil (mismo contenido que las páginas públicas).
 */
export async function GET(
  _req: Request,
  { params }: { params: Promise<{ doc: string }> }
) {
  const doc = getLegalDoc((await params).doc);
  if (!doc) {
    return NextResponse.json({ error: "Documento no encontrado" }, { status: 404 });
  }
  return NextResponse.json(doc);
}
