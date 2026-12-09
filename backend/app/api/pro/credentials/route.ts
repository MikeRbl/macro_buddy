import { NextRequest, NextResponse } from "next/server";
import { requireProfessional } from "@/lib/coach";
import { addCredential, CredentialError, credentialsByOwner, serializeCredential } from "@/lib/credentials";

/** GET /api/pro/credentials → mis documentos (sin el archivo). */
export async function GET(req: NextRequest) {
  const pro = await requireProfessional(req);
  if (pro instanceof NextResponse) return pro;
  const map = await credentialsByOwner([pro._id]);
  return NextResponse.json(map.get(pro._id.toString()) ?? []);
}

/** POST /api/pro/credentials (multipart: `title`, `file`) → sube un documento. */
export async function POST(req: NextRequest) {
  const pro = await requireProfessional(req);
  if (pro instanceof NextResponse) return pro;
  let form: FormData;
  try {
    form = await req.formData();
  } catch {
    return NextResponse.json({ error: "Envía el documento como formulario (multipart)." }, { status: 400 });
  }
  const file = form.get("file");
  if (!(file instanceof File)) {
    return NextResponse.json({ error: "Falta el archivo." }, { status: 400 });
  }
  try {
    const doc = await addCredential(pro._id, {
      title: form.get("title"),
      filename: file.name,
      bytes: new Uint8Array(await file.arrayBuffer()),
    });
    return NextResponse.json(serializeCredential(doc), { status: 201 });
  } catch (e) {
    if (e instanceof CredentialError) return NextResponse.json({ error: e.message }, { status: e.status });
    throw e;
  }
}
