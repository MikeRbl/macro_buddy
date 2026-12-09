import mongoose from "mongoose";
import { connectDB } from "@/lib/db";

export const dynamic = "force-dynamic";

/// Health check para el hosting (Render lo usa para saber si el servicio
/// está vivo) y para revisar rápido desde el navegador que el API responde.
export async function GET() {
  let db = "down";
  try {
    await connectDB();
    db = mongoose.connection.readyState === 1 ? "up" : "connecting";
  } catch {
    db = "down";
  }
  return Response.json({ ok: true, db, at: new Date().toISOString() });
}
