import mongoose from "mongoose";
import CoachLink from "@/models/CoachLink";
import Credential from "@/models/Credential";

type Id = mongoose.Types.ObjectId | string;

export const MAX_CREDENTIALS = 6;
export const MAX_CREDENTIAL_BYTES = 4 * 1024 * 1024;

/** Error con código HTTP para las credenciales. */
export class CredentialError extends Error {
  constructor(
    public status: number,
    message: string
  ) {
    super(message);
  }
}

/**
 * Tipo real del archivo por sus primeros bytes (no por la extensión ni por
 * lo que diga el navegador). Solo PDF, JPG, PNG o WebP; lo demás, `null`.
 */
export function sniffMime(bytes: Uint8Array): "application/pdf" | "image/jpeg" | "image/png" | "image/webp" | null {
  const ascii = (from: number, to: number) => String.fromCharCode(...bytes.subarray(from, to));
  if (bytes.length >= 5 && ascii(0, 5) === "%PDF-") return "application/pdf";
  if (bytes.length >= 3 && bytes[0] === 0xff && bytes[1] === 0xd8 && bytes[2] === 0xff) return "image/jpeg";
  if (bytes.length >= 8 && bytes[0] === 0x89 && ascii(1, 4) === "PNG" && bytes[4] === 0x0d && bytes[5] === 0x0a) {
    return "image/png";
  }
  if (bytes.length >= 12 && ascii(0, 4) === "RIFF" && ascii(8, 12) === "WEBP") return "image/webp";
  return null;
}

export function serializeCredential(c: {
  _id: { toString(): string };
  title: string;
  filename: string;
  mime: string;
  size: number;
  createdAt?: Date | null;
}) {
  return {
    id: c._id.toString(),
    title: c.title,
    filename: c.filename,
    mime: c.mime,
    size: c.size,
    uploadedAt: c.createdAt?.toISOString() ?? null,
  };
}

/** Credenciales (sin el archivo) de varios profesionales, por id. */
export async function credentialsByOwner(ownerIds: Id[]) {
  const docs = await Credential.find({ user_id: { $in: ownerIds } })
    .sort({ createdAt: 1 })
    .lean()
    .exec();
  const map = new Map<string, ReturnType<typeof serializeCredential>[]>();
  for (const d of docs) {
    const key = d.user_id.toString();
    map.set(key, [...(map.get(key) ?? []), serializeCredential(d)]);
  }
  return map;
}

export async function addCredential(
  ownerId: Id,
  input: { title: unknown; filename: string; bytes: Uint8Array }
) {
  const title = typeof input.title === "string" ? input.title.trim().slice(0, 80) : "";
  if (!title) throw new CredentialError(400, "Ponle un nombre al documento, por ejemplo “Cédula profesional”.");
  if (input.bytes.length === 0) throw new CredentialError(400, "El archivo está vacío.");
  if (input.bytes.length > MAX_CREDENTIAL_BYTES) throw new CredentialError(413, "El archivo pesa más de 4 MB.");
  const mime = sniffMime(input.bytes);
  if (!mime) throw new CredentialError(415, "Sube un PDF o una imagen JPG, PNG o WebP.");
  if ((await Credential.countDocuments({ user_id: ownerId }).exec()) >= MAX_CREDENTIALS) {
    throw new CredentialError(409, `Puedes tener hasta ${MAX_CREDENTIALS} documentos. Elimina uno para subir otro.`);
  }
  const filename = (input.filename || "documento").replace(/[^\p{L}\p{N}._ -]/gu, "_").slice(0, 120);
  return Credential.create({
    user_id: ownerId,
    title,
    filename,
    mime,
    size: input.bytes.length,
    data: Buffer.from(input.bytes),
  });
}

/**
 * El archivo de una credencial, si quien lo pide puede verlo: el propio
 * profesional o un usuario con vínculo pendiente o activo con él.
 */
export async function readableCredential(viewerId: Id, credentialId: string) {
  if (!mongoose.isValidObjectId(credentialId)) return null;
  const doc = await Credential.findById(credentialId).select("+data").exec();
  if (!doc) return null;
  if (doc.user_id.toString() === viewerId.toString()) return doc;
  const linked = await CoachLink.exists({
    professional_id: doc.user_id,
    patient_id: viewerId,
    status: { $in: ["pending", "active"] },
  }).exec();
  return linked ? doc : null;
}
