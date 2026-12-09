import mongoose from "mongoose";

/**
 * Documento que un profesional sube para respaldar su perfil (cédula,
 * certificado, diploma). Opcional y sin validar por Macrobuddy: solo se
 * muestra a sus pacientes para que juzguen por sí mismos.
 * El archivo va en Mongo (máx. 4 MB): no hay almacenamiento de archivos aparte.
 */
const credentialSchema = new mongoose.Schema(
  {
    user_id: {
      type: mongoose.Schema.Types.ObjectId,
      ref: "User",
      required: true,
      index: true,
    },
    title: { type: String, required: true, trim: true, maxlength: 80 },
    filename: { type: String, required: true, trim: true, maxlength: 120 },
    mime: {
      type: String,
      enum: ["application/pdf", "image/jpeg", "image/png", "image/webp"],
      required: true,
    },
    size: { type: Number, required: true },
    data: { type: Buffer, required: true, select: false },
  },
  { timestamps: true }
);

export type Credential = mongoose.InferSchemaType<typeof credentialSchema>;

export default (mongoose.models.Credential as mongoose.Model<Credential>) ??
  mongoose.model<Credential>("Credential", credentialSchema);
