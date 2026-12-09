import mongoose from "mongoose";

const userSchema = new mongoose.Schema(
  {
    username: { type: String, required: true, unique: true, trim: true },
    email: {
      type: String,
      required: true,
      unique: true,
      trim: true,
      lowercase: true,
    },
    full_name: { type: String, trim: true },
    // Vacío en cuentas creadas con Google (no tienen contraseña propia).
    password_hash: { type: String },
    // `false` mientras el usuario no confirme el código enviado a su correo.
    // Cuentas viejas no tienen el campo: se toman como verificadas.
    email_verified: { type: Boolean },
    // Código de verificación pendiente (solo el hash, nunca el código).
    email_verification: {
      type: new mongoose.Schema(
        {
          code_hash: String,
          expires_at: Date,
          sent_at: Date,
          attempts: { type: Number, default: 0 },
        },
        { _id: false }
      ),
    },
    // `sub` de la cuenta de Google vinculada (inicio de sesión con Google).
    google_id: { type: String, unique: true, sparse: true },
    weight: { type: Number },
    height: { type: Number },
    // Grasa corporal estimada (%) reportada por el usuario (opcional).
    body_fat: { type: Number, min: 0, max: 100 },
    // Historial de registro diario de peso "YYYY-MM-DD" -> weight.
    // Cap de 365 entradas para acotar el documento; el más reciente gana.
    weight_logs: {
      type: [
        new mongoose.Schema(
          { date: String, weight: Number },
          { _id: false }
        ),
      ],
      default: [],
    },
    gender: {
      type: String,
      enum: ["male", "female", "other", "prefer_not_to_say"],
    },
    // Metas diarias de macros
    target_calories: { type: Number, default: 2500 },
    target_protein: { type: Number, default: 150 },
    target_carbs: { type: Number, default: 250 },
    target_fats: { type: Number, default: 70 },
    // Modo guiado por coach: bloquea la edición de macros/rutinas en el cliente
    // Se deriva de los vínculos activos (lib/coach.ts → syncGuidedMode);
    // el usuario ya no puede cambiarlo.
    is_guided_mode: { type: Boolean, default: false },
    role: { type: String, enum: ["user", "professional"], default: "user" },
    // Aceptación del Aviso de privacidad y Términos (lib/legal.ts) y
    // consentimiento expreso para datos sensibles de salud (LFPDPPP).
    legal_acceptance: {
      type: new mongoose.Schema(
        {
          version: { type: String, required: true },
          terms_accepted_at: { type: Date, required: true },
          privacy_accepted_at: { type: Date, required: true },
          sensitive_data_consent_at: { type: Date, required: true },
        },
        { _id: false }
      ),
    },
    // Solo si role = professional.
    professional_profile: {
      type: new mongoose.Schema(
        {
          display_name: { type: String, required: true, trim: true, maxlength: 80 },
          specialty: {
            type: String,
            enum: ["nutritionist", "trainer", "both", "doctor"],
            required: true,
          },
          license_id: { type: String, trim: true, maxlength: 40 },
        },
        { _id: false }
      ),
    },
  },
  { timestamps: true }
);

export type User = mongoose.InferSchemaType<typeof userSchema>;

export default (mongoose.models.User as mongoose.Model<User>) ??
  mongoose.model<User>("User", userSchema);